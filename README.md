# NixOS Configurations

This repository contains the configuration for my nixos systems. This readme is also a collection of some important commands.

## Install

Either use nixos anywhere or the NixOS Installer and clone the repo afterwards.

### nixos-anywhere

```bash
nix run github:nix-community/nixos-anywhere -- --generate-hardware-config nixos-generate-config ./hosts/<hostname>/hardware-configuration.nix --flake .#<hostname> --target-host root@<ip address>
```

Copy over the secrets.

Rebuild the system:

```nix
sudo nixos-rebuild switch --flake ~/nixos-config
```

### NixOS Installer

Use the installer for the installation if you want to configure the disk layout that way.

Then enable the following option:

```nix
nix.settings.experimental-features = ["nix-command" "flakes"];
```

Additionally add `git` to the system packages.

Copy over the secrets.

Clone the repo:

```bash
git clone git@github.com:JonaWe/nix-config.git
```

Rebuild the system:

```nix
sudo nixos-rebuild switch --flake ~/nixos-config

## Reformat disk

This is an experimental feature and should not be used if you have important data on your drive.

```bash
disko --mode format --dry-run ./hosts/<hostname>/disko-config.nix

```

Forward port via ssh for syncthing setup

```bash
ssh -L 9998:localhost:8384 home.lab
```


## Maintaining the rootless homelab services (`ant`)

Most services on `ant` are rootless podman quadlets. Their unit does **not** live
in the system manager — it lives in the service user's own systemd instance under
`/var/lib/homes/<user>/.config/containers/systemd/`. `systemctl status <name>`
as root will therefore tell you the unit does not exist.

List every rootless service and the user it runs as:

```bash
ls /var/lib/homes/*/.config/containers/systemd/*.container \
  | sed 's|/var/lib/homes/||; s|/.config/containers/systemd/| -> |'
```

The user is **not** always named like the container — `arr` runs `jellyfin`,
`hass` runs `home-assistant`, and the unit for open-webui is `open-webui.service`
under the user `openwebui`. Check this list before concluding a service is down.

### Logs

Simplest, straight from root, no impersonation needed:

```bash
journalctl _SYSTEMD_USER_UNIT=<name>.service _UID=$(id -u <user>) -n 50
journalctl _SYSTEMD_USER_UNIT=<name>.service _UID=$(id -u <user>) -f     # follow
```

The container's own stdout (often more useful for the application itself):

```bash
cd /tmp && runuser -u <user> -- env XDG_RUNTIME_DIR=/run/user/$(id -u <user>) \
  HOME=/var/lib/homes/<user> podman logs --tail 50 <container>
```

Both the `cd /tmp` and the `HOME=` matter: without them podman fails with
`cannot chdir to /root: Permission denied`. The `cgroup-manager` and
`enable-linger` warnings it prints are harmless noise.

Note that `podman logs` only covers the current container and is lost when the
container is recreated. Services with a log volume (e.g. bambuddy writes to
`/opt/services/bambuddy/logs/`) keep a fuller history there.

### Status and restart

```bash
runuser -u <user> -- env XDG_RUNTIME_DIR=/run/user/$(id -u <user>) \
  systemctl --user status <name>.service
runuser -u <user> -- env XDG_RUNTIME_DIR=/run/user/$(id -u <user>) \
  systemctl --user restart <name>.service
```

After repeated start failures systemd latches the unit; clear it first:

```bash
runuser -u <user> -- env XDG_RUNTIME_DIR=/run/user/$(id -u <user>) \
  systemctl --user reset-failed <name>.service
```

**A `nixos-rebuild switch` does not restart these services.** It relinks the
quadlet and runs a daemon-reload — the switch output says
`reloading user units for <user>...` — but the container keeps running its old
definition. After changing a `.container` file, always restart it by hand, or
the change silently has no effect.

`systemctl --user restart` recreates the container from the image, so anything
written into the container's filesystem by hand is discarded.

### Helper functions

Drop these in a shell on `ant` to avoid retyping the incantation:

```bash
hlctl()   { local u=$1; shift; runuser -u "$u" -- \
              env XDG_RUNTIME_DIR=/run/user/"$(id -u "$u")" systemctl --user "$@"; }
hlpodman() { local u=$1; shift; (cd /tmp && runuser -u "$u" -- \
              env XDG_RUNTIME_DIR=/run/user/"$(id -u "$u")" \
              HOME=/var/lib/homes/"$u" podman "$@"); }

hlctl mosquitto restart mosquitto.service
hlpodman mosquitto logs --tail 20 mosquitto
```

`podman exec` and `podman restart` do not work this way — they need a real user
session and fail on cgroup permissions. Use `systemctl --user restart` to restart,
and a throwaway `podman run` against the same volumes to run one-off commands:

```bash
cd /tmp && runuser -u nextcloud -- env XDG_RUNTIME_DIR=/run/user/$(id -u nextcloud) \
  HOME=/var/lib/homes/nextcloud podman run --rm \
  --userns keep-id:uid=33,gid=33 \
  -v /opt/services/nextcloud/data:/var/www/html:Z \
  --entrypoint php docker.io/library/nextcloud:34.0.3 /var/www/html/occ status
```
