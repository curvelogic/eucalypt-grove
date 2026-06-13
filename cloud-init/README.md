# cloud-init from Eucalypt

> A compact eucalypt model → an instance-bootstrap `#cloud-config`.

## The corpus

cloud-init is how a cloud instance configures itself on first boot — the
packages to install, files to write, commands to run, and users to create,
all in a `#cloud-config` YAML document passed as user-data. Real configs
repeat themselves (the same base packages and ops users on every host) and
interleave (write a config file, then run a command that uses it), and a
typo surfaces only after the instance has booted.

## The contrast with Terraform

The Terraform corpus is about *references* — one resource's apply-time
output wired into another, caught by handles. A cloud-config has none of
that: it is a flat document. So eucalypt earns its keep differently here:

- **Composition** — a host is a base config plus the roles it plays
  (Docker, monitoring, ...). `combine` merges role fragments,
  *concatenating* the list-valued keys (`packages`, `runcmd`, `users`,
  `write_files`) so roles stack instead of clobbering one another — the
  list-merge that plain YAML can't express.
- **Templating** — `write_files` content is computed from values (an nginx
  server block from a `domain` and a `webroot`), once, rather than copied
  into several places by hand.
- **Fan-out** — users and files come from ordinary lists.

The output is the literal text cloud-init expects, produced with
`eu -x text`: the `#cloud-config` header plus `render-as(:yaml)` of the
config block.

## Modules

| File | |
|------|---|
| `cloud-init.eu` | `cloud-config` (render a config block to the `#cloud-config` text), `write-file` / `user` entry helpers, and `combine` — the fragment merge that *concatenates* the list-valued keys (`packages`, `runcmd`, `users`, `write_files`, ...) while deep-merging the rest. |
| `roles.eu` | A library of reusable role fragments — `base`, `ops-user(login, key)`, `docker`, `node-exporter`, `nginx(domain, webroot)` — each a partial `#cloud-config` that `combine` stacks into a host. Parameterised roles template their content from arguments. |

## Running

From this directory:

```sh
eu test tests.eu                                     # run the invariants
eu check --strict *.eu examples/*.eu                 # type-check
eu -x text examples/web-server.eu > web.user-data    # render a config
eu -x text examples/composed.eu  > host.user-data
eu examples/fleet.eu             > fleet.yaml        # fan out a host->user-data manifest
```

The output is a `#cloud-config` document, ready to pass as instance
user-data — an AWS `user_data`, a GCP `user-data` metadata value, or a
libvirt / multipass cloud-init seed.

## Examples

- `examples/web-server.eu` — an nginx host whose server block is templated
  from a `domain` and a `webroot`: change either and the file content and
  the `runcmd` follow. Braces in the template are escaped (`\{` `\}`) so
  they survive interpolation.
- `examples/composed.eu` — one host built by `combine`-ing three role
  fragments (base + Docker + monitoring). The list-valued keys concatenate,
  so the roles compose cleanly; a host is just the list of roles it plays.
- `examples/fleet.eu` — composition, templating and fan-out together: a
  list of hosts, each turned into its own `#cloud-config` by combining
  `roles` (with `nginx` templated for that host's domain), the whole fleet
  produced by an ordinary `map`. Add a row and a user-data document appears.
- `examples/with-asset.eu` — embedding an external asset: a real
  `service.sh` (lint-able, syntax-highlighted) is pulled in with a eucalypt
  **text import** (`service-lines=text@service.sh`), rejoined, and dropped
  into a `write_files` entry — the script is authored as a script, not
  pasted into a YAML string and hand-escaped.

## Why no handles?

cloud-init runs *on the instance*, after Terraform (or whatever) has
created it — there are no other resources to reference, so the handle
pattern from the Terraform corpus simply doesn't apply. What carries over
is the rest of the eucalypt toolkit: blocks as first-class data, list and
block transforms, string templating, and a real merge. This corpus is the
case for eucalypt as a *templating and composition* language, not only a
reference-checker.
