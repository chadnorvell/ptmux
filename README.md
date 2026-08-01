# ptmux

`ptmux` attaches to a persistent tmux session through a temporary grouped
session. Disconnecting destroys only the temporary view, leaving the persistent
session and its processes running.

## Why

If you rely on long-lived tmux sessions, you may have encountered some rough
edges:

- Naively attaching to the session in another terminal window doesn't let you
  look at different tmux panes in each terminal window; the view state is
  synced.

- You can accidentally kill the session itself if you kill the last attached
  window.

- If your tmux session lives on a remote machine, you have to first connect to
  the machine and then to the tmux session.

None of these is catastrophic and they all already have solutions. `ptmux` just
makes it easier to use those solutions.

- Grouped sessions are used to allow each window to have its own view (e.g. of
  different panes). Those sessions are cleaned up as soon as their parent
  process (e.g. the terminal emulator) dies.

- You never work directly in the persistent session. It's created as detached
  the first time you connect to it, and you only connect to disposable grouped
  sessions. So you can kill those sessions without a care in the world, because
  you can't accidentally kill the persistent session.

- You use the same entry point to connect to a persistent tmux session locally
  or over SSH. The only difference is that for the latter, you provide an SSH
  host.

`ptmux` makes it easier to use tmux in this specific scenario. It's not a new
or better tmux.

## Usage

`ptmux` has no dependencies other than bash and tmux, so you could just clone
this repo and `alias ptmux='<repo>/ptmux-connect.sh'`.

Assuming it's available as `ptmux`:

```console
ptmux my-session                 # connect locally
ptmux my-session user@devbox     # connect over SSH
ptmux -CC my-session             # connect locally with iTerm integration
ptmux -CC my-session user@devbox # connect remotely with iTerm integration

# alternatively, define your default SSH host via an env var
PTMUX_HOST=user@devbox ptmux my-session
```

The first non-flag argument is the session name. An optional second non-flag
argument is an SSH host. Dash-prefixed arguments are forwarded to tmux as
global flags. Remote hosts only need bash and tmux; no ptmux installation is
required there. If no host argument is provided, `PTMUX_HOST` is used when it
is set. An explicit host argument takes precedence over `PTMUX_HOST`.

If you have Nix, you can run it directly from the flake:

```console
nix run . -- my-session
nix run . -- my-session user@devbox
nix run . -- -CC my-session
nix run . -- -CC my-session user@devbox
```

... or install the `ptmux` command into your profile:

```console
nix profile install .
ptmux my-session
```

If you're on NixOS, add the flake as an input, import its default module, and
enable it:

```nix
{
  imports = [ inputs.ptmux.nixosModules.default ];
  programs.ptmux.enable = true;
}
```

With nix-darwin, use the corresponding Darwin module:

```nix
{
  imports = [ inputs.ptmux.darwinModules.default ];
  programs.ptmux.enable = true;
}
```
