## Name scalar values typed references return, so scalar and antiscalar results never mix.
##   Shared by every algebra's reference. Bridge embeds each into its own coefficient of
##   library's multivector. So one definition serves, rather than one per module (Article II.9).

{.experimental: "strictFuncs".}


type  #  Define values typed references return beside plain `float`, which lands in 𝟏.
  Antiscalar* = distinct float  ## Define value landing in 𝟙, i.e. antiscalar.
  ScalarHomogeneous* = object
    ## Define homogeneous scalar, i.e. s𝟏 + t𝟙; radius root of round object returns it.
    ##   Real object holds root on 𝟙, imaginary one on 𝟏, as 𝟏 ⟇ 𝟏 = -𝟙 at cga4d and cga5d.
    s*, t*: float


func `==`*(a, b: Antiscalar): bool {.borrow.}
  ## Compare antiscalars exactly; suites compare through tolerance on images instead.
