package sspanel

import (
	"bytes"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"

	"github.com/XrayR-project/XrayR/api"
	log "github.com/sirupsen/logrus"
)

func TestKOJOVersionHandling(t *testing.T) {
	const trojan = `"server":"example.org;port=443#8443|host=example.org"`
	const v2ray = `"server":"example.org;8443;0;ws;tls;path=/test|host=example.org"`
	const modern = `"custom_config":{"offset_port_node":"9443","network":"ws","security":"tls"}`
	for _, tc := range []struct {
		name, kind, data string
		port             uint32
		notice, expired  int
		status, disable  bool
	}{
		{"missing-trojan", "Trojan", trojan, 8443, 1, 0, true, false},
		{"missing-v2ray", "V2ray", v2ray, 8443, 1, 0, true, false},
		{"empty", "V2ray", v2ray + `,"version":""`, 8443, 1, 0, true, false},
		{"blank", "Trojan", trojan + `,"version":"  "`, 8443, 1, 0, true, false},
		{"old", "Trojan", trojan + `,"version":"2021.10"`, 8443, 0, 3, true, false},
		{"threshold", "V2ray", modern + `,"version":"2021.11"`, 9443, 0, 0, true, false},
		{"modern", "V2ray", modern + `,"version":"2023.2"`, 9443, 0, 0, false, false},
		{"forced-legacy", "Trojan", trojan + `,"version":"2023.7"`, 8443, 0, 0, false, true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			var output bytes.Buffer
			prev := log.StandardLogger().Out
			log.SetOutput(&output)
			defer log.SetOutput(prev)
			var posts atomic.Int32
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.URL.Path != "/mod_mu/nodes/7/info" {
					http.NotFound(w, r)
					return
				}
				w.Header().Set("Content-Type", "application/json")
				if r.Method == http.MethodPost {
					posts.Add(1)
					fmt.Fprint(w, `{"ret":1,"data":"ok"}`)
					return
				}
				fmt.Fprintf(w, `{"ret":1,"data":{"type":"ss-panel-v3-mod_Uim",%s}}`, tc.data)
			}))
			defer srv.Close()
			c := New(&api.Config{APIHost: srv.URL, NodeID: 7, NodeType: tc.kind, DisableCustomConfig: tc.disable})
			for i := 0; i < 3; i++ {
				n, err := c.GetNodeInfo()
				if err != nil || n == nil || n.Port != tc.port || !n.EnableTLS || n.NodeType != tc.kind {
					t.Fatalf("unexpected node: %+v, err=%v", n, err)
				}
			}
			if err := c.ReportNodeStatus(&api.NodeStatus{}); err != nil {
				t.Fatal(err)
			}
			if (posts.Load() == 1) != tc.status || posts.Load() > 1 {
				t.Fatalf("unexpected status POST count: %d", posts.Load())
			}
			got := output.String()
			if strings.Count(got, "no API version supplied") != tc.notice ||
				strings.Count(got, "The panel version is expired") != tc.expired {
				t.Fatalf("unexpected log: %s", got)
			}
		})
	}
}
