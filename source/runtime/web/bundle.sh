#!/bin/sh
# Joins the parts of the web runtime into one script on the standard output, inside a function of its own, in the order the desktop runtime
# has them (the C files of source/runtime/desktop are included in the same one). They share one scope: no modules, no tools besides sh and cat.
#
#   sh bundle.sh > cherry_web.js

dir=$(dirname "$0")

cat "$dir/header.txt"
printf '(function () {\n  "use strict";\n\n'
for part in web_base web_fs web_window web_opengl web_audio web; do
  cat "$dir/$part.js"
  printf '\n'
done
printf '})();\n'
