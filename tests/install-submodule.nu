use std/assert

let root = (mktemp -d)
let source = ($root | path join source)
let repo = ($root | path join repo)
let home = ($root | path join home)
let installer = ($env.PWD | path join install.nu)
let example = ($env.PWD | path join examples .nushellrc.example)

try {
  mkdir $source $repo $home
  ^git -C $source init -q
  ^git -C $source config user.name test
  ^git -C $source config user.email test@example.com
  "submodule contents" | save ($source | path join contents.txt)
  ^git -C $source add contents.txt
  ^git -C $source commit -qm fixture

  ^git -C $repo init -q
  ^git -C $repo config user.name test
  ^git -C $repo config user.email test@example.com
  ^git -C $repo -c protocol.file.allow=always submodule add -q $source nushell/nu_scripts
  ^git -C $repo add .gitmodules nushell/nu_scripts
  ^git -C $repo commit -qm fixture

  let clone = ($root | path join clone)
  ^git clone -q --no-local $repo $clone
  cp $installer ($clone | path join install.nu)
  mkdir ($clone | path join examples)
  cp $example ($clone | path join examples .nushellrc.example)
  cd $clone
  with-env {
    HOME: $home
    USERPROFILE: $home
    XDG_CONFIG_HOME: ($home | path join .config)
    APPDATA: ($home | path join AppData Roaming)
    GIT_ALLOW_PROTOCOL: file
  } {
    ^nu -n install.nu
  }

  let setting = (^git config --local --get submodule.recurse | complete)
  assert equal $setting.exit_code 0 "installer should enable recursive submodules"
  assert equal ($setting.stdout | str trim) "true"
  assert equal (open --raw nushell/nu_scripts/contents.txt | str trim) "submodule contents"

  "updated contents" | save --force ($source | path join contents.txt)
  ^git -C $source add contents.txt
  ^git -C $source commit -qm update
  with-env {GIT_ALLOW_PROTOCOL: file} {
    ^git -C ($repo | path join nushell nu_scripts) pull -q --ff-only
    ^git -C $repo add nushell/nu_scripts
    ^git -C $repo commit -qm "update submodule"
    ^git pull -q --ff-only
  }
  assert equal (open --raw nushell/nu_scripts/contents.txt | str trim) "updated contents"
  print "installer submodule test passed"
} catch {|err|
  cd $env.FILE_PWD
  rm -rf $root
  error make $err
}
cd $env.FILE_PWD
rm -rf $root
