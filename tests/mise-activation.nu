use std/assert
source ../nushell/autoload.nu

let old = {major: 0, minor: 117}
let current = {major: 0, minor: 118}
let future = {major: 1, minor: 0}
let generated = "def parse-vars [] { $in | from csv --noheaders --no-infer | rename 'op' 'name' 'value' }"
let compatible = "def parse-vars [] { $in | from csv --noheaders | rename 'op' 'name' 'value' }"
let unrelated = "def other [] { $in | from csv --noheaders | rename a b c }"

assert equal ($generated | mise-compatible-activation $old) $generated
assert equal ($compatible | mise-compatible-activation $old) $generated
assert equal ($generated | mise-compatible-activation $current) $compatible
assert equal ($generated | mise-compatible-activation $future) $compatible
assert equal ($compatible | mise-compatible-activation $current) $compatible
assert equal ($unrelated | mise-compatible-activation $old) $unrelated

print "mise activation compatibility tests passed"
