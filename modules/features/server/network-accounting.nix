{ ... }: {

  flake.nixosModules.network-accounting = { config, lib, ... }: let
    node = config.services.prometheus.exporters.node;
    directory = "node-exporter-textfiles";
    systemctl = "${config.systemd.package}/bin/systemctl";

    # Inspecting the collector's own serviceConfig would recurse into its script.
    services = lib.attrNames (lib.filterAttrs
      (name: service:
        name != "network-accounting" &&
        (service.serviceConfig.IPAccounting or false) == true
      )
      config.systemd.services
    );
  in {
    services.prometheus.exporters.node = {
      enabledCollectors = [ "textfile" ];
      extraFlags = [ "--collector.textfile.directory=/run/${directory}" ];
    };

    systemd.services.network-accounting = {
      description = "Export systemd network counters to Node Exporter";
      serviceConfig = {
        Type = "oneshot";
        # DynamicUser would hide the preserved directory under /run/private.
        User = node.user;
        Group = node.group;
        RuntimeDirectory = directory;
        RuntimeDirectoryMode = "0700";
        RuntimeDirectoryPreserve = "yes";
        UMask = "0077";
      };

      script = ''
        output="$RUNTIME_DIRECTORY/network.prom"
        tmp="$output.tmp"
        trap 'rm -f "$tmp"' EXIT

        {
          echo '# TYPE service_network_receive_bytes_total counter'
          echo '# TYPE service_network_transmit_bytes_total counter'

          for service in ${lib.escapeShellArgs services}; do
            stats=$(${systemctl} show -p IPIngressBytes -p IPEgressBytes -- "$service.service") || continue
            label=''${service//\\/\\\\}

            while IFS='=' read -r property value; do
              [[ "$value" =~ ^[0-9]+$ ]] || continue
              # systemd uses UINT64_MAX for unavailable counters.
              [[ "$value" != 18446744073709551615 ]] || continue

              case "$property" in
                IPIngressBytes) direction=receive ;;
                IPEgressBytes) direction=transmit ;;
                *) continue ;;
              esac

              printf 'service_network_%s_bytes_total{service="%s"} %s\n' \
                "$direction" "$label" "$value"
            done <<< "$stats"
          done
        } > "$tmp"

        mv "$tmp" "$output"
      '';
    };

    systemd.timers.network-accounting = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "15s";
        OnUnitActiveSec = "15s";
        AccuracySec = "1s";
      };
    };
  };

}
