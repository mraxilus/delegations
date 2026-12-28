discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
matrix: "-d:dance_ontology.tolerance_places=5"
errormsg: "Tolerance should keep 6 to 13 decimal places; got `5`."
file: "fatal.nim"
"""
## Hold that build refuses tolerance of one decimal place fewer than range holds.

{.experimental: "strictFuncs".}

import ../src/dance_ontology/measure
