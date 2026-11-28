# Building and publishing

| Mode | Produces | Needs a login |
|---|---|---|
| `--verify` | nothing; compiles and reports | no |
| *(no flag)* — live window, watches for edits | a preview; the build stays in memory | no |
| `--publish` | a **signed** `.riv` on disk | **yes** |
| `--publish=local` | the explicit synonym of the bare form above | **yes** |
| `--publish=web` | a hosted page: build, sign, upload | **yes** |
| `--unpublish=web` | takes a hosted page down | **yes** |
| `--list-published` | where this project is published, local and web | no\* |
| `--test` | runs the `Tests` scripts | no |
| `--screenshot` | a png of one frame, rendered headless | no |

\* `--list-published` reads the API only if the project already has a
`pages:` binding — an unpublished project answers entirely from disk and
exits 0. When the project does have a `pages:` binding, a failure to read the
web row causes `--list-published` to exit non-zero and print the reason to stderr.
`--list-published=web` always needs a session: it asks for the Workspace's live
pages, not this project's.

The build modes are mutually exclusive — pick one. Running with no flag is the
default: it opens the live window and rebuilds as you edit.

Only handing the work on needs a session: `--publish` to ship it, `--rev` and
`rive push` to pass it to the editor. The session is checked live, so those
fail offline even with stored credentials.

## Which one you want

**`--verify` while authoring.** Full local compile — RML, Luau, WGSL — writing
nothing. It is the fastest loop, so it is what to run after every edit. See
[luau/protocols.md](luau/protocols.md#checking-a-script).

**`--publish` for a `.riv` file.** It writes the signed `.riv` to disk, as do
`--publish=web` and `rive build` on their way to a page or an app. The
scripts are compiled server-side and signed, and the account decides the
watermark unless `rive.yaml` sets `alwaysWatermark: true`. `--verify`,
`--test`, `--screenshot` and the live window keep the build in memory. A
publish the plan watermarks says so, naming the Workspace it counts against,
with where to upgrade, or for anyone who can't change that Workspace's plan,
who to ask:

```
watermarked: Acme is on a plan with the Rive splash screen. Upgrade to publish without it: https://rive.app/pricing
watermarked: Acme is on a plan with the Rive splash screen. Ask an admin of Acme to upgrade.
```

### Signing in

`--publish` and `--rev` require a signed-in session:

```bash
rive login
```

That prints a URL and a short code. Approve it in a browser on any device and
the CLI picks the session up, and the session persists — you do it once, not
per build. On a desktop it opens the page for you; over SSH, on a remote box or
under an agent, open the URL wherever you have a browser. Check that the page
shows the same code as your terminal before you approve.

`rive whoami` shows who you are signed in as, `rive logout` clears it.

Signing is a separate matter from the session. Watch builds **unsigned**, and the live window plays unsigned scripts without complaint —
so watching a file tells you nothing about whether it is shippable. Only
`--publish` signs.

Without it, `--publish` stops before sending anything and writes no file.
Somewhere no one can sign in at all — CI, a container — every other mode still
works, so you can author, build, test and capture.
Handing the work on, with `--publish` or `--rev`, has to run somewhere signed
in.

Credentials live outside the project — `~/.config/rive/app.rive.cli/` on
macOS and Linux, Credential Manager on Windows. A process with a different
`HOME` or user reports `Not logged in` even on a machine where you *are*
signed in, which is the usual reason an automated run fails when the same
command works in your own shell.

## Why signing exists

**A `.riv` whose scripts are unsigned is rejected by the CDN and the web
runtimes.** Nothing local tells you this: the CLI's own viewer builds with
tooling enabled and plays unsigned files happily, so a project can look
finished, run correctly in front of you, and fail the moment it is served.

If a file contains scripts and is destined for the web, it has to be built with
`--publish`. If it has no scripts, the distinction does not arise.

## What `--publish` does

1. Compiles locally first — syntax errors and WGSL problems still stop the
   build before anything is sent.
2. POSTs the rewritten Luau and WGSL to Rive's compile service and polls for
   the result.
3. Writes the returned bytecode plus a 64-byte aggregate signature into the
   built file.

It writes `build/<name>.riv`, or the folder `--output-dir` names.

**It fails closed.** Auth failure, network failure, or a timeout means no file
is written — you never get a silently-unsigned build from a publish that went
wrong.

A large file still publishes, with a `riv-size` warning that names its
largest embedded assets. See [assets.md](assets.md#large-files).

The signing service has two hard caps, and the publish fails with its error
when a project goes over either:

| Limit | |
|---|---|
| 1000 scripts | more is an error, not a truncation |
| 10 MB request | the compiled payload total |

A project with **zero** scripts skips the service entirely and writes an
unsigned `.riv`, which is correct — there is nothing to sign.

## Exporting for the editor

`--rev=<path>` writes a `.rev`, on its own or alongside `--publish`:

```bash
rive myproject --rev=myproject.rev
```

The `.rev` is always unsigned source — it is the editable document, not a
runtime artifact — so signing has no bearing on it. It does need a session,
though: a `.rev` is the handoff into the editor, the same artifact
`rive push` delivers, so exporting one requires `rive login`. The window's
**File ▸ Export .rev…** is the same thing by another route and asks for the
same session.

`--rev` does not combine with
`--verify`, which by design writes nothing, nor with `--test`,
`--screenshot` or `--semantics`, which exit before the export.

Before handing a multi-artboard file to the editor, give each artboard an `x`
and `y`: that is its stage position, and artboards without one all land on
the origin. See [format.md](format.md#document-structure).

## Pushing to a Rive file

`rive push` skips the on-disk `.rev` entirely: it builds and sends the document
straight to a Rive file in your workspace, so the project opens from the
editor's file browser with a revision history.

```bash
rive login                        # once: same session as --publish
rive push                         # first push: creates the file, later
                                  # pushes update it
```

The first push creates the file (picking or prompting for a project) and
records it under `push:` in `rive.yaml`; every later push replaces its content
and adds a named entry to the revision history. [push.md](push.md) has the
full story.

`push`/`pull` move the *source document* between the CLI and the Rive editor,
for round-trip authoring with revision history; publishing ships the *built
artifact* to consumers. Different destinations, different things travel.

## Publishing to the web

```bash
rive myproject --publish=web      # build, sign, and host it at a url
```

Same signed build as `--publish`, uploaded to a page anyone can open — no
account needed to view it. Unlike `--rev` and `rive push`, which hand over the
editable document, this ships the built artifact: a url that plays, not a
project that opens.

The page belongs to a Workspace, and its name identifies it: publishing that
name again replaces what the url serves. `--list-published=web` shows every
live page in the Workspace, and `--unpublish=web` takes one down.
[publish-web.md](publish-web.md) has the full story.

## Scripting the one-shots

Exit codes are typed, so a pipeline can branch without parsing stderr:

| Code | Meaning |
|---|---|
| 0 | ok |
| 1 | build errors, or any failure without a more specific code |
| 2 | bad command line |
| 3 | not logged in, or the session was rejected |
| 6 | test cases failed (the build itself was fine) |
| 7 | a service could not be reached — safe to retry |
| 8 | this CLI is below the published minimum — run `rive update` |
| 9 | the monthly CLI allowance is used up; upgrade, top up or wait for the reset |
| 10 | a publish from a project with no `push.fileId` needs a Workspace; `rive workspace <id>` with an id it lists (for `--publish=web`, `--workspace=<id>`) |

Except when an outdated CLI exits 8 before command dispatch, `--format=json`
on `--verify`, `--publish` or `--test` prints one JSON envelope
on stdout (`{"success", "command", "data", "errors", "warnings",
"allowance", "credits", "workspace"}`) with the problem list (script, line,
message) or the test results (counts plus each failure's group path) under
`data`. Lines and columns are 1-based. Logs stay on stderr, so stdout is only
the envelope. `allowance` is `null` unless the run hit the monthly allowance,
and `credits` is `null` unless the run used credits; see below. `workspace`
names the Workspace the publish counts against when the server names one
(`id`, `name`, `personal`, `admin`; the account is `personal` with a `null`
name), else it is `null`.

Without `--format=json`, `--publish` prints the file it wrote on stdout, so
the path can be taken the way `--publish=web` hands back a url:

```bash
path=$(rive myproject --publish --quiet | tail -1)
```

It prints nothing there when nothing was written, for example when the output
directory can't be written to. The build itself still succeeded, so the exit
code is 0, and the reason is a status line that `--quiet` hides: test the path
rather than the status.

```bash
[ -n "$path" ] || { echo "nothing was published" >&2; exit 1; }
```

Publishing (`--publish`, `--publish=local`, `--publish=web`) and `rive build`
need Editor access to the Workspace the publish counts against (see below),
and edit access to the file in `push.fileId` when there is one. Without it,
nothing counts and the CLI prints the reason on stderr, even with `--quiet`,
and exits 1: "You need edit access to this file to publish it from the CLI.
Ask an admin of <Workspace> for edit access." for a Viewer of the file, "You
can't edit file <id>, ..." for a file deleted or out of reach, and "You're a
Viewer in <Workspace>, ..." for the Workspace an unbound project counts
against. With `--format=json` the line is in `errors`. On `--publish=web`, a
refusal for the page's Workspace (that Viewer line, or the list below) ends
with "A web publish counts against the page's Workspace, so pass
--workspace=<id> with one where you're an Editor."

### The monthly allowance

Some plans cap how many pushes and publishes the CLI makes a month. On Free
it's 50, pushes and publishes together. The Workspace that owns the file
counts them. A project with no `push.fileId` counts against the current
Workspace (`rive workspace <id>` sets it), or with none set, the only
Workspace where you're an Editor, and that Workspace's plan decides the
watermark too. `--publish=web` counts against the page's Workspace instead.
An Editor in several with none set gets a list instead, nothing counts, and
the CLI exits 10, `rive build` included:

```
Choose the Workspace this publish counts against with `rive workspace <id>`.
  2201  Acme
  408   Beta
```

`rive workspace 2201` settles it for every later publish, and `rive workspace`
shows your role (Editor or Viewer) in each.

An account with no Workspace at all gets a Free one: `rive login` creates it,
and for a session from before that, so does the next account command, or an
unbound publish the server refuses because the account has none, which is
then sent once more. A terminal is asked for its name; an agent gets "NAME's
Workspace" after the profile. The CLI prints `created a Free Workspace: NAME
(ID)` and leaves the current Workspace alone, since a lone Workspace where
you're an Editor counts anyway. If creating it fails, the command carries on
and a publish prints the server's refusal. `rive workspace create <name>`
makes another Free Workspace and switches to it, printing `created a Free
Workspace: NAME (ID), now the current one`; `--format=json` prints
`{ id, name }`.

- A push counts when it completes. Before sending anything, `rive push` checks
  that the Workspace has one left.
- A publish counts when it starts, before signing, so a publish whose signing
  fails later still counts. A signed `.riv` for local testing
  (`--publish=local`) counts like any other publish.
- `--publish=web` counts once, as a publish.
- App builds (`rive build`) never count. Neither do pulls, or previewing
  locally with `--serve` or the live window.

Once the cap is reached, the next push or publish is refused with nothing
sent, and the CLI prints the reason with an upgrade link (a top-up link when
credits ran out, see below) and exits 9:

```
Monthly CLI allowance used up in Acme: 50 of 50 publishes and pushes. Resets Dec 1, 2026 (UTC). Upgrade: https://rive.app/pricing
```

Someone who can't change Acme's plan gets "Ask an admin of Acme to upgrade."
in place of the link. It never retries that refusal. With `--format=json` the
line is in `errors`, and `allowance` holds the same answer as fields: `code`
(`cli_allowance_exhausted`), `message`, `scope` (`actions` or `pushes`),
`limit`, `used`, `resetsAt`, `upgradeUrl`, `reason`, `topUpUrl` and
`workspace` (`id`, `name`, `personal`, `admin`). `reason` and `topUpUrl` are
`null` here; see the credits case below.

At 20% or less left, a run prints one warning on stderr, also added to
`warnings`, with the same swap for someone who can't upgrade:

```
CLI allowance in Acme: 9 of 50 publishes and pushes left this month (resets Dec 1). Upgrade: https://rive.app/pricing
```

On Voyager, a push or publish past the allowance is paid with the
Workspace's credits, the same balance the AI Agent uses (included credits
first, then top-ups). It succeeds as usual, and the CLI prints one line on
stderr in place of the warning above, also added to `warnings`:

```
Monthly CLI allowance used up, so this publish was paid with credits ($0.01). $12.34 in this Workspace's credits left. Top up: https://rive.app/pricing
```

Before sending anything, `rive push` says so too: "Monthly CLI allowance
used up, so credits will pay for pushes past it." With `--format=json`,
`credits` holds the same answer as fields: `action` (`publish`; `rive push`
prints no JSON), `spentCents` (what this run spent, in US cents),
`balanceCents` (the credits left after it) and `topUpUrl`. A number the
server did not send is `null`.

When the Workspace's credits can't pay for the next push or publish, it is
refused as above and the CLI exits 9, but the line links to topping up
instead of upgrading:

```
Monthly CLI allowance used up in Acme: 500 of 500 publishes and pushes, and the Workspace is out of credits. Top up credits or wait for the reset on Dec 1, 2026 (UTC). Top up: https://rive.app/pricing
```

In `allowance`, `reason` is then `credits` and `topUpUrl` holds the same
link. `upgradeUrl` is still there.

`rive doctor [dir]` checks the environment those commands assume: version and
pending updates, the session, the live-link port, and the project's
`rive.yaml`. It exits 1 only when a check hard-fails, and takes
`--format=json` too.

## In short

```bash
rive login                              # once, for --publish, --rev, push

rive myproject --verify                 # compile check           (no login)
rive myproject                          # live window             (no login)
rive myproject --publish                # the .riv you ship       (login)
rive myproject --rev=out.rev            # an editable .rev        (login)
rive myproject --publish=web            # host it at a url        (login)
rive myproject --list-published         # where is this published (login if web-published)
rive doctor myproject                   # is the environment sane (no login)
```

### Choosing a local export folder

Local publishing defaults to `output.dir` in `rive.yaml` (or `build`).
Use `--output-dir=<directory>` to override the folder for that invocation:

```sh
rive myproject --publish=local --output-dir=/path/to/exports
rive myproject --list-published=local --output-dir=/path/to/exports
```

Relative folders are resolved against the project directory. The `.riv` keeps
its project name, and supporting assets are written alongside it. This does not
edit `rive.yaml` or change subsequent builds. The flag also works with
`--list-published` to override the local row; it is rejected for web publishing.

In the editor's Local publish panel, **Choose folder…** opens a folder picker at
the configured output directory (or its nearest existing parent). Selecting a
folder overrides the destination for that panel; cancelling preserves it.
**Use project default** clears the selection and follows `rive.yaml` again.
