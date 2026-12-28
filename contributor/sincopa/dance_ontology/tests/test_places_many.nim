discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
matrix: "-d:dance_ontology.tolerance_places=14"
errormsg: "Tolerance should keep 6 to 13 decimal places; got `14`."
file: "fatal.nim"
"""
## Hold that build refuses tolerance of one decimal place more than range holds.

{.experimental: "strictFuncs".}

import ../src/dance_ontology/measure
