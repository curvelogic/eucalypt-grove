# Tailscale ACLs from Eucalypt

> A compact eucalypt model → a Tailscale tailnet **policy file** (HuJSON / JSON).

## The corpus

A Tailscale policy file governs who can reach what on a tailnet: `groups`
of users, `tagOwners` for machine tags, `hosts`, the `acls` that grant
access, and Tailscale `ssh` rules. It is one document of cross-referencing
sections, written in HuJSON (JSON with comments).

## The pain

Every reference is a *stringly-typed* selector — `group:eng`, `tag:server`,
`prod-db:5432`. A group is defined in one section and referenced by that
exact string in several others, and a typo (`group:enng`) doesn't fail:
the policy loads, and quietly grants or denies the wrong machines. The
strings also repeat — the same `group:eng` across a dozen rules.

## The eucalypt approach

A selector is a *value*. Define a group or tag once and reference it by
binding; a typo'd reference is an unresolved eucalypt variable, caught at
build time. Rules are built from helpers, and the `group:` / `tag:` keyed
sections are derived from a plain block of names, so each name is written
once:

```eu
eng: ts.group("eng")            # bind the selector once
# ... a typo `enng` below is an unresolved variable, not a silent policy hole
ts.allow([eng], [ts.to(servers, "22,443")])
```

The output is the JSON a tailnet policy file accepts (HuJSON is a superset
of JSON), produced with `eu -j`.

## Modules

| File | |
|------|---|
| `tailscale.eu` | `group` / `tag` selector builders, `to` (a `dst:ports` destination), `allow` (an accept ACL), `ssh-accept` / `ssh-check` (Tailscale SSH rules), and `with-prefix` (build the `group:` / `tag:` keyed `groups` / `tagOwners` from a plain block of names). |

## Running

From this directory:

```sh
eu test tests.eu                          # run the invariants
eu check --strict *.eu examples/*.eu      # type-check
eu -j examples/tailnet.eu > policy.hujson # render the policy file
```

Apply the result through the admin console's **Access Controls** editor, or
the Tailscale API / a GitOps workflow (e.g. the `tailscale/gitops-acls`
action) that posts the policy file.

## Examples

- `examples/tailnet.eu` — a small tailnet: engineering and ops groups, a
  `server` and a `ci` tag, a database host, the ACLs that grant access, and
  a Tailscale SSH rule. Every selector is bound once and referenced, so the
  whole policy stays consistent and a typo can't slip through.

## Why this isn't Terraform

Like the Terraform corpus, a Tailscale policy is full of cross-references —
but they are *static*, resolved when the policy loads, not apply-time
outputs of other resources. So there are no handles; the lever is binding
the selectors as values and letting eucalypt's name resolution catch the
typos. Same goal — consistency, no stringly-typed mistakes — reached with
plain variables rather than the handle pattern.
