def gam [] {
  git commit --amend --no-edit --all
}

def gpr [] {
  git pull --rebase
}

def dadjoke [] {
  http get https://icanhazdadjoke.com --headers [Accept text/plain]
}

# Update installed tools and prune unused mise versions.
#
# A failed step doesn't stop the later ones; failures are reported together at the end.
def up [] {
  let steps = [
    {name: 'Homebrew', tool: brew, run: {||
      brew update
      with-env {HOMEBREW_NO_ASK: '1'} { brew upgrade }
      brew cleanup
    }}
    {name: 'mise upgrade', tool: mise, run: {|| mise up --no-prune }}
    {name: 'GitHub CLI extensions', tool: gh, run: {|| gh extension upgrade --all }}
    {name: 'skills', tool: skills, run: {|| skills update -g }}
    {name: 'Copilot plugins', tool: copilot, run: {||
      copilot plugin marketplace update
      copilot plugin update --all
    }}
    {name: 'Claude plugins', tool: claude, run: {||
      claude plugin marketplace update
      # The list has one entry per project a plugin is installed in, but an update
      # only sees the current directory, so repeating it per entry does nothing more.
      let plugins = (
        claude plugin list --json
        | from json
        | where {|p| $p.enabled and not ($p.id | str ends-with '@builtin') }
        | select id scope
        | uniq
      )
      for plugin in $plugins {
        claude plugin update $plugin.id --scope $plugin.scope
      }
    }}
    {name: 'mise reshim', tool: mise, run: {|| mise reshim }}
    {name: 'mise prune', tool: mise, run: {|| mise prune -y }}
  ]

  # `try` also catches Ctrl+C. It arrives as the interrupted tool's exit code (killed by
  # SIGINT, a conventional 130, or Windows' STATUS_CONTROL_C_EXIT), or as Nushell's own
  # error, which has no exit code, when no tool was running.
  let interrupted_exit_codes = [-2 130 -1073741510]
  let is_interrupt = {|error|
    $error.exit_code? in $interrupted_exit_codes or $error.msg == 'Operation interrupted'
  }
  mut failed = []

  for step in $steps {
    if (which $step.tool | is-empty) { continue }

    # After a failed upgrade, pruning could remove the versions still in use.
    if $step.name == 'mise prune' and 'mise upgrade' in $failed {
      print 'Skipping mise prune because mise upgrade failed.'
      continue
    }

    let error = (try { do $step.run; null } catch {|e| $e })
    if $error == null { continue }
    if (do $is_interrupt $error) {
      error make --unspanned {msg: $'up interrupted during ($step.name)'}
    }

    print --stderr $"($step.name) failed:\n($error.rendered)"
    $failed = ($failed | append $step.name)
  }

  if ($failed | is-not-empty) {
    error make --unspanned {msg: $'up finished with failures: ($failed | str join ", ")'}
  }
}
