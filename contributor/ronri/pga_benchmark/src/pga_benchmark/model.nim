## Derive bytes one call moves, from counts read out of C and sizes of what it reads and writes.
##   Bytes moved are sum of five causes:
##     - operands read, and result written;
##     - whole-object zero fills, and whole-object copies;
##     - intermediates materialised.
##   Sizes come from type stems C names:
##     - library's dense multivector is 8 × 2^dimensions, and its typed motor half that;
##     - typed reference objects are their Nim sizes;
##     - scalars are eight bytes.
##
##   Cost: model counts bytes named by code, not cache lines touched. It ranks forms
##     by bytes moved, and is not measurement of traffic. Article VIII.1 holds it modelled,
##     never promoted to measured.

{.experimental: "strictFuncs".}

import std/strutils

import ./inspector
import ./reference/[conformal2, conformal3, rigid2, rigid3]


type BytesMoved* = object  ## Define bytes one call moves, by cause.
  bytes_read*: int  ## Count bytes of operands read, i.e. sum of parameter sizes.
  bytes_written*: int  ## Count bytes of result written once.
  bytes_zeroed*: int
    ## Count bytes of zero fills, each at size of type it fills.
  bytes_copied*: int
    ## Count bytes of whole-object copies, i.e. copies times result size.
    ##   So copy that function folds from callee of other result counts at wrong size.
    ##     No library function copies at pin, so this names no wrong figure there (2027-01-01).
  bytes_intermediates*: int
    ## Count bytes of local multivector intermediates, i.e. intermediates times multivector size.
  bytes_moved*: int  ## Count bytes of every cause together.


func sizeOfStem*(stem: string, size_multivector: int, module = ""): int =
  ## Read bytes of type named by C stem; zero for stems model does not know.
  ##   Typed stems repeat across algebras at other sizes. So module of function reading them
  ##   names reference whose types they are. 3D Euclidean reference serves where module names none.
  case stem
  of "Multivector": size_multivector
  of "MultivectorMotor": size_multivector div 2  # typed motor: bases of even antigrade, half of all
  of "MultivectorScalars": 16  # scalar and antiscalar, eight bytes each
  of "float", "int", "Antiscalar": 8
  of "ScalarHomogeneous": sizeof(ScalarHomogeneous)  # scalar and antiscalar of radius root
  else:
    if module.endsWith("rigid2"):
      case stem
      of "Point": sizeof(rigid2.Point)
      of "Line": sizeof(rigid2.Line)
      of "Motor": sizeof(rigid2.Motor)
      else: 0
    elif module.endsWith("conformal2"):
      case stem
      of "PointRound": sizeof(conformal2.PointRound)
      of "Dipole": sizeof(conformal2.Dipole)
      of "Circle": sizeof(conformal2.Circle)
      of "PointFlat": sizeof(conformal2.PointFlat)
      of "LineFlat": sizeof(conformal2.LineFlat)
      of "LineCarrier": sizeof(conformal2.LineCarrier)
      else: 0
    else:
      case stem
      of "Point": sizeof(rigid3.Point)
      of "Line": sizeof(rigid3.Line)
      of "Plane": sizeof(rigid3.Plane)
      of "Motor": sizeof(rigid3.Motor)
      of "PointRound": sizeof(conformal3.PointRound)
      of "Dipole": sizeof(conformal3.Dipole)
      of "Circle": sizeof(conformal3.Circle)
      of "Sphere": sizeof(conformal3.Sphere)
      of "PointFlat": sizeof(conformal3.PointFlat)
      of "LineFlat": sizeof(conformal3.LineFlat)
      of "PlaneFlat": sizeof(conformal3.PlaneFlat)
      of "PlaneCarrier": sizeof(conformal3.PlaneCarrier)
      of "Vector3": sizeof(rigid3.Vector3)
      else: 0


func modelBytesMoved*(function: FunctionC, counts: Counts, size_multivector: int): BytesMoved =
  ## Derive bytes one call of function moves, given its counts.
  doAssert counts.fills_unsized == 0,
    "Each fill should name type whose bytes inspector reads; got `" & $counts.fills_unsized &
        "` without in `" & function.name & "`."
  var read = 0
  for stem in function.parameters: read += sizeOfStem(stem, size_multivector, function.module)
  let written = sizeOfStem(function.stem_result, size_multivector, function.module)
  result = BytesMoved(
    bytes_read: read,
    bytes_written: written,
    bytes_zeroed: counts.bytes_zeroed,
    bytes_copied: counts.copies * written,
    bytes_intermediates: counts.intermediates * size_multivector,
  )
  result.bytes_moved = result.bytes_read + result.bytes_written + result.bytes_zeroed +
      result.bytes_copied + result.bytes_intermediates
