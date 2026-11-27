// Step 1: Discover all Docker containers
discovery.docker "containers" {
  host             = "unix:///var/run/docker.sock"
  refresh_interval = "5s"
}
// Step 2: Relabel + DROP monitoring containers (loki, grafana, alloy)
discovery.relabel "app_containers" {
  targets = discovery.docker.containers.targets
  // Extract container name
  rule {
    source_labels = ["__meta_docker_container_name"]
    target_label  = "container"
    regex         = "/(.*)"
    replacement   = "$1"
  }
  // DROP loki, grafana, alloy, promtail containers
  rule {
    source_labels = ["__meta_docker_container_name"]
    regex         = "/(loki|grafana|prometheus|cadvisor|ab85fe8e1307_loki).*"
    action        = "drop"
  }
  // Keep stream label
  rule {
    source_labels = ["__meta_docker_container_log_stream"]
    target_label  = "stream"
  }
  // Keep service label
  rule {
    source_labels = ["__meta_docker_container_label_com_docker_compose_service"]
    target_label  = "service"
  }
}
// Step 3: Collect logs from app containers only
loki.source.docker "app_logs" {
  host             = "unix:///var/run/docker.sock"
  targets          = discovery.relabel.app_containers.output
  forward_to       = [loki.write.default.receiver]
  refresh_interval = "5s"
}
// Step 4: Send to Loki
loki.write "default" {
  endpoint {
    url = "http://64.227.173.254:3100/loki/api/v1/push"
    basic_auth {
      username = "lokiuser"
      password = "lokiuser123"
    }
  }
}
