#!/bin/bash -

### handle arguments

tag=
target=HEAD
title=
file=Documentation/RELEASE_NOTES.md

case $# in
3)
    app="$1"
    tag="$2"
    title="$3"
    diff_filename="${app}_ios_changes.diff"
    ;;
4)
    app="$1"
    tag="$2"
    title="$3"
    diff_filename="$4"
    ;;
*)
    echo "usage: $0 app_name tag gist_title [diff_filename]"
    echo "  e.g. $0 pines pines_v4.8.0.5 'Q426 iOS Changes' q426_ios_changes.diff"
    exit 1
esac

### git diff

set -e

git diff $tag $target -- $file

echo
read -p 'Create gist [n] ? ' ans
case "$ans" in
[Yy]*)
    ;;
*)
    echo gist not created.
    exit 1
    ;;
esac

# create the gist

git diff $tag $target -- $file \
    | gh gist create - -f $diff_filename -d "$title" -w
