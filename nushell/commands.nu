def gam [] {
  git commit --amend --no-edit --all
}

def gpr [] {
  git pull --rebase
}

def dadjoke [] {
  http get https://icanhazdadjoke.com --headers [Accept text/plain]
}

# Update installed tools; preview and confirm before pruning mise versions.
def up [] {
  if not (which brew | is-empty) {
    brew update
    with-env {HOMEBREW_NO_ASK: '1'} { brew upgrade }
    brew cleanup
  }

  if not (which mise | is-empty) {
    mise up --no-prune
  }

  if not (which gh | is-empty) {
    gh extension upgrade --all
  }

  if not (which skills | is-empty) {
    skills update -g
  }

  if not (which copilot | is-empty) {
    copilot plugin marketplace update
    copilot plugin update --all
  }

  if not (which claude | is-empty) {
    claude plugin marketplace update
    let plugins = (claude plugin list --json | from json)
    for plugin in ($plugins | where {|p| $p.enabled and not ($p.id | str ends-with '@builtin') }) {
      claude plugin update $plugin.id --scope $plugin.scope
    }
  }

  if not (which mise | is-empty) {
    mise reshim
    mise prune --dry-run
    let answer = (input 'Prune unused mise versions? [y/N] ' | str trim | str lowercase)
    if $answer in ['y' 'yes'] {
      mise prune -y
    }
  }
}
