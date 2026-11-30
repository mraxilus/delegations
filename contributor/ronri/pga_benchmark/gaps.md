# Gaps

The driver writes this file. To make it again, run `nim r tools/build.nim gaps`, which reads
`baseline/*.json`. Do not edit it by hand. Every gap keeps its number, because
`baseline/docket.json` holds the numbers and the driver reuses none. The pinned compiler emits C for
the `bench` entry, and the inspector counts that C. A cell gives the library value first and the
reference value second.

A gap is over where the library spends more than its reference. It is also over where the library
spends a zero fill, an intermediate, an error check, an allocation or a NaN. Time is over where the
library median is more than 1.25 times the reference median. A gap is met in every other case. Bytes
are modelled movement for each call, and runtime measurements are medians of the last bench that ran
by hand.

Each operation carries two lower bounds, and the library stands above both. The multivector lower
bound is what the algebra demands of any implementation over a dense multivector. It is derived from
the axioms, and it is never measured. The type optimised lower bound is the typed reference, which
is measured rather than derived. Work that reaches the first bound changes no type, and work that
reaches the second changes every one.

Each algebra below carries a table of multivector lower bounds. That bound spends no zero fill, no
intermediate, no error check and no allocation, and it moves its operands read once plus its result
written once. It rests on the operation alone, so one row serves every measurand that spells that
operation. The last column is what the library spends there, as multiplies over bytes moved. An
operation whose shape carries no rule is absent, rather than present without ground.

A shape of several steps names a chain, which the library composes from several operators. The bound
of a chain sums what each step demands, and a step that carries no rule adds nothing. Such a bound
is an estimate of that chain, and never a proved minimum, because a special routine can share work
between steps. Every other bound in these tables is derived from the axioms alone.

## Causes

- **D01, over.** Dense products spend every Cayley-table term where typed forms spend few. Evidence:
  243 gaps. The widest is cga5d/partner_round_point, which spends 518 multiplies against 10. Closes
  when no typed gap spends more multiplies than its reference.
- **D02, over.** Library calls run slower than typed forms beyond the band. Evidence: 371 gaps. The
  worst is cga5d/carrier_co_round_point, at 52.6 ns against 0.4 ns. Closes when no gap's library
  median exceeds 1.25 times its reference's.
- **D03, over.** Operators zero-fill their full-width result before they write it. Evidence: 74 of
  228 library functions. The most is cga5d `⊛(Multivector)` with 73. Closes when no library function
  calls `nimZeroMem`.
- **D04, over.** Operator chains build full-width intermediates. Evidence: 54 of 228 library
  functions. The most is cga5d `⊛(Multivector)` with 6. Closes when no library function declares a
  local multivector.
- **D05, over.** Error-flag checks survive into release builds. Evidence: 76 of 228 library
  functions. The most is cga5d `⊛(Multivector)` with 109. Closes when no library function branches
  on `nimErr_`. The pinned compiler with `--panics:on` already emits none in either implementation.
  A user of the library must know to pass it.
- **D06, over.** Sign and permutation operators cross the module boundary as calls. Evidence: 8 of
  158 library operators that a measurand times, for example rga4d `{}(Multivector,int)`. Closes when
  every library operator that a measurand times and that spends no multiply, add or subtract is
  inline.
- **D07, over.** The radius norm returns NaN where 𝐦 ∘ 𝐦 is negative. Evidence: cga5d/norm_radius,
  cga5d/norm_radius_round_point, cga5d/norm_radius_dipole, cga5d/norm_radius_circle,
  cga5d/norm_radius_sphere, cga4d/norm_radius, and 3 more. Closes when every bench measurement's NaN
  share is zero.
- **D08, over.** A transform by motor spells three products, because it has no operator of its own.
  Evidence: rga4d/transform_point_motor, rga4d/transform_line_motor, rga4d/transform_plane_motor,
  rga3d/transform_point_motor, rga3d/transform_line_motor. Closes when every catalogued measurand
  spells one library function.
- **D09, over.** The library refuses norms that the reference carries. Evidence: cga5d/norm_center
  `|⊙`, cga4d/norm_center `|⊙`. Closes when the catalogue's missing list is empty.
- **D10, unmeasured.** The library builds compile-time Cayley tables and drops some, by the audit's
  reading. Evidence: no emitted C reaches it. The audit read `cayleys.nim`. Closes when the project
  measures tables built against tables used. Nothing here reads compile time.

## rga4d

This algebra has 4 dimensions, a rigid metric and a 128-byte multivector. The inspector took the
counts on 2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model
207, with nim `14991af742d0833503741fd9a0918133d1bcf8a4`, pga
`7ef9f4dbfaaad9c229feee3787e16f25b612ab63` and flags `-d:release`. The bench ran 5 times on
2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model 207, over
40 rounds of 1024 objects each. Each time is the median of those runs. The allocation gauge was
live.
Gaps: 111. Over 86, met 25, unmeasured 0.

| Id | Measurand | Mul | Div | Bytes | Int | Chk | ns | Status |
|----|-----------|-----|-----|-------|-----|-----|----|--------|
| G001 | wedge | 81/– | 0/– | 384/– | 0/– | 0/– | 20.0/– | met |
| G002 | wedge_anti | 81/– | 0/– | 384/– | 0/– | 0/– | 18.4/– | met |
| G003 | wedge_dot | 192/– | 0/– | 384/– | 0/– | 0/– | 48.1/– | met |
| G004 | wedge_dot_anti | 192/– | 0/– | 384/– | 0/– | 0/– | 47.1/– | met |
| G005 | dot | 8/– | 0/– | 384/– | 0/– | 0/– | 7.9/– | met |
| G006 | dot_anti | 8/– | 0/– | 384/– | 0/– | 0/– | 6.3/– | met |
| G007 | contract_bulk | 54/– | 0/– | 384/– | 0/– | 0/– | 12.2/– | met |
| G008 | contract_weight | 27/– | 0/– | 384/– | 0/– | 0/– | 7.9/– | met |
| G009 | expand_bulk | 27/– | 0/– | 384/– | 0/– | 0/– | 7.2/– | met |
| G010 | expand_weight | 54/– | 0/– | 384/– | 0/– | 0/– | 13.6/– | met |
| G011 | add | 0/– | 0/– | 512/– | 0/– | 0/– | 4.0/– | over |
| G012 | subtract | 0/– | 0/– | 384/– | 0/– | 0/– | 4.0/– | met |
| G013 | project_central | 108/– | 0/– | 768/– | 1/– | 2/– | 23.2/– | over |
| G014 | project_central_anti | 135/– | 0/– | 768/– | 1/– | 2/– | 30.6/– | over |
| G015 | project_orthogonal | 135/– | 0/– | 768/– | 1/– | 2/– | 31.0/– | over |
| G016 | project_orthogonal_anti | 108/– | 0/– | 768/– | 1/– | 2/– | 21.9/– | over |
| G017 | scale | 16/– | 0/– | 264/– | 0/– | 0/– | 5.5/– | met |
| G018 | bulk | 0/– | 0/– | 256/– | 0/– | 0/– | 3.2/– | met |
| G019 | weight | 0/– | 0/– | 256/– | 0/– | 0/– | 6.1/– | met |
| G020 | complement_right | 0/– | 0/– | 256/– | 0/– | 0/– | 3.7/– | met |
| G021 | complement_left | 0/– | 0/– | 256/– | 0/– | 0/– | 6.1/– | met |
| G022 | reverse | 0/– | 0/– | 256/– | 0/– | 0/– | 6.4/– | met |
| G023 | reverse_anti | 0/– | 0/– | 256/– | 0/– | 0/– | 3.5/– | met |
| G024 | dual_bulk | 0/– | 0/– | 256/– | 0/– | 0/– | 5.2/– | met |
| G025 | dual_weight | 0/– | 0/– | 256/– | 0/– | 0/– | 3.2/– | met |
| G026 | negate | 0/– | 0/– | 256/– | 0/– | 0/– | 3.2/– | met |
| G027 | norm_bulk | 8/– | 0/– | 304/– | 1/– | 1/– | 2.5/– | over |
| G028 | norm_weight | 8/– | 0/– | 304/– | 1/– | 1/– | 2.5/– | over |
| G316 | norm_bulk_squared | 8/– | 0/– | 256/– | 0/– | 0/– | 7.0/– | met |
| G317 | norm_weight_squared | 8/– | 0/– | 256/– | 0/– | 0/– | 5.1/– | met |
| G029 | norm | 16/– | 0/– | 480/– | 2/– | 4/– | 3.5/– | over |
| G030 | normalize_bulk | 24/– | 1/– | 512/– | 1/– | 1/– | 5.1/– | over |
| G031 | normalize_weight | 24/– | 1/– | 512/– | 1/– | 1/– | 5.0/– | over |
| G032 | unitize | 24/– | 1/– | 512/– | 1/– | 1/– | 5.0/– | over |
| G033 | attitude | 0/– | 0/– | 256/– | 0/– | 0/– | 3.2/– | met |
| G034 | select_grade | 0/– | 0/– | 392/– | 0/– | 0/– | 14.2/– | over |
| G035 | select_grade_anti | 0/– | 0/– | 392/– | 0/– | 1/– | 14.4/– | over |
| G036 | select_part | – | – | – | – | – | 0.9/– | met |
| G037 | support | 162/– | 0/– | 896/– | 2/– | 3/– | 48.3/– | over |
| G038 | support_anti | 162/– | 0/– | 896/– | 2/– | 3/– | 49.8/– | over |
| G039 | wedge_point_point | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 19.9/2.7 | over |
| G040 | wedge_line_point | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 19.9/3.5 | over |
| G041 | wedge_point_line | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 19.9/3.6 | over |
| G042 | wedge_anti_plane_plane | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 18.4/2.8 | over |
| G043 | wedge_anti_plane_line | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 18.4/3.5 | over |
| G044 | wedge_anti_line_plane | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 18.3/3.4 | over |
| G045 | wedge_anti_line_line | 81/6 | 0/0 | 384/104 | 0/0 | 0/0 | 18.4/2.4 | over |
| G046 | wedge_anti_point_plane | 81/4 | 0/0 | 384/72 | 0/0 | 0/0 | 18.4/1.9 | over |
| G047 | dot_point_point | 8/3 | 0/0 | 384/72 | 0/0 | 0/0 | 7.9/1.5 | over |
| G048 | dot_line_line | 8/3 | 0/0 | 384/104 | 0/0 | 0/0 | 8.0/1.7 | over |
| G049 | dot_plane_plane | 8/1 | 0/0 | 384/72 | 0/0 | 0/0 | 8.0/1.1 | over |
| G050 | dot_anti_point_point | 8/1 | 0/0 | 384/72 | 0/0 | 0/0 | 6.3/1.1 | over |
| G051 | dot_anti_line_line | 8/3 | 0/0 | 384/104 | 0/0 | 0/0 | 6.3/1.6 | over |
| G052 | dot_anti_plane_plane | 8/3 | 0/0 | 384/72 | 0/0 | 0/0 | 6.2/1.5 | over |
| G053 | wedge_dot_anti_motor_motor | 192/48 | 0/0 | 384/192 | 0/0 | 0/0 | 48.1/10.9 | over |
| G054 | transform_point_motor | –/35 | –/0 | –/128 | –/0 | –/0 | 94.5/9.1 | over |
| G055 | transform_line_motor | –/52 | –/0 | –/160 | –/0 | –/0 | 94.9/13.0 | over |
| G056 | transform_plane_motor | –/35 | –/0 | –/128 | –/0 | –/0 | 97.0/9.4 | over |
| G057 | project_orthogonal_point_plane | 135/14 | 0/0 | 768/96 | 1/0 | 2/0 | 31.1/3.5 | over |
| G058 | project_orthogonal_point_line | 135/19 | 0/0 | 768/112 | 1/0 | 2/0 | 31.0/4.3 | over |
| G059 | project_orthogonal_line_plane | 135/27 | 0/0 | 768/128 | 1/0 | 2/0 | 31.1/5.6 | over |
| G060 | support_line | 162/9 | 0/0 | 896/80 | 2/0 | 3/0 | 48.4/2.4 | over |
| G061 | support_plane | 162/6 | 0/0 | 896/64 | 2/0 | 3/0 | 48.3/1.7 | over |
| G062 | support_anti_point | 162/6 | 0/0 | 896/64 | 2/0 | 3/0 | 50.1/1.6 | over |
| G063 | support_anti_line | 162/9 | 0/0 | 896/80 | 2/0 | 3/0 | 50.0/2.4 | over |
| G064 | reverse_anti_motor | 0/0 | 0/0 | 256/128 | 0/0 | 0/0 | 3.5/1.6 | over |
| G065 | unitize_motor | 24/12 | 1/1 | 512/128 | 1/0 | 1/0 | 5.1/3.3 | over |
| G066 | norm_weight_motor | 8/4 | 0/0 | 304/72 | 1/0 | 1/0 | 2.5/1.8 | over |
| G067 | norm_bulk_motor | 8/4 | 0/0 | 304/72 | 1/0 | 1/0 | 2.5/2.1 | over |
| G068 | complement_right_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.7/0.8 | over |
| G069 | complement_left_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.3/0.8 | over |
| G070 | reverse_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.4/0.8 | over |
| G071 | reverse_anti_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.5/0.8 | over |
| G072 | dual_bulk_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 5.2/0.9 | over |
| G073 | dual_weight_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.2/0.9 | over |
| G074 | bulk_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.2/0.9 | over |
| G075 | weight_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.1/0.9 | over |
| G076 | norm_bulk_point | 8/3 | 0/0 | 304/40 | 1/0 | 1/0 | 2.5/2.1 | over |
| G077 | norm_weight_point | 8/0 | 0/0 | 304/40 | 1/0 | 1/0 | 2.5/0.4 | over |
| G318 | norm_bulk_squared_point | 8/3 | 0/0 | 256/40 | 0/0 | 0/0 | 7.0/0.7 | over |
| G319 | norm_weight_squared_point | 8/1 | 0/0 | 256/40 | 0/0 | 0/0 | 5.1/0.4 | over |
| G078 | unitize_point | 24/4 | 1/1 | 512/64 | 1/0 | 1/0 | 5.2/1.5 | over |
| G079 | attitude_point | 0/0 | 0/0 | 256/40 | 0/0 | 0/0 | 3.2/0.7 | over |
| G080 | complement_right_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.7/1.5 | over |
| G081 | complement_left_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.1/1.5 | over |
| G082 | reverse_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.2/2.0 | over |
| G083 | reverse_anti_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.5/2.0 | over |
| G084 | dual_bulk_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 5.2/2.5 | over |
| G085 | dual_weight_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.2/1.5 | over |
| G086 | bulk_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.2/2.6 | over |
| G087 | weight_line | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.1/2.5 | over |
| G088 | norm_bulk_line | 8/3 | 0/0 | 304/56 | 1/0 | 1/0 | 2.5/2.1 | over |
| G089 | norm_weight_line | 8/3 | 0/0 | 304/56 | 1/0 | 1/0 | 2.5/2.1 | over |
| G320 | norm_bulk_squared_line | 8/3 | 0/0 | 256/56 | 0/0 | 0/0 | 7.0/0.9 | over |
| G321 | norm_weight_squared_line | 8/3 | 0/0 | 256/56 | 0/0 | 0/0 | 5.1/0.9 | over |
| G090 | unitize_line | 24/9 | 1/1 | 512/96 | 1/0 | 1/0 | 5.2/3.7 | over |
| G091 | attitude_line | 0/0 | 0/0 | 256/80 | 0/0 | 0/0 | 3.2/1.0 | over |
| G092 | complement_right_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.7/0.8 | over |
| G093 | complement_left_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.1/0.8 | over |
| G094 | reverse_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.3/0.8 | over |
| G095 | reverse_anti_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.5/0.8 | over |
| G096 | dual_bulk_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 5.2/0.9 | over |
| G097 | dual_weight_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.1/0.9 | over |
| G098 | bulk_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.1/0.9 | over |
| G099 | weight_plane | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.1/0.9 | over |
| G100 | norm_bulk_plane | 8/0 | 0/0 | 304/40 | 1/0 | 1/0 | 2.5/0.4 | over |
| G101 | norm_weight_plane | 8/3 | 0/0 | 304/40 | 1/0 | 1/0 | 2.5/2.1 | over |
| G322 | norm_bulk_squared_plane | 8/1 | 0/0 | 256/40 | 0/0 | 0/0 | 7.0/0.4 | over |
| G323 | norm_weight_squared_plane | 8/3 | 0/0 | 256/40 | 0/0 | 0/0 | 5.1/0.7 | over |
| G102 | unitize_plane | 24/7 | 1/1 | 512/64 | 1/0 | 1/0 | 5.2/3.5 | over |
| G103 | attitude_plane | 0/0 | 0/0 | 256/80 | 0/0 | 0/0 | 3.2/2.5 | over |

### Multivector lower bound

| Op | Shape | Mul | Div | Roots | Bytes | Library mul/bytes |
|----|-------|-----|-----|-------|-------|-------------------|
| `∧` | Wedge | 81 | 0 | 0 | 384 | 81/384 |
| `∨` | Wedge | 81 | 0 | 0 | 384 | 81/384 |
| `⟑` | Geometric | 192 | 0 | 0 | 384 | 192/384 |
| `⟇` | Geometric | 192 | 0 | 0 | 384 | 192/384 |
| `∙` | FormScalar | 8 | 0 | 0 | 264 | 8/384 |
| `∘` | FormScalar | 8 | 0 | 0 | 264 | 8/384 |
| `∨★` | ContractBulk | 54 | 0 | 0 | 384 | 54/384 |
| `∨☆` | ContractWeight | 27 | 0 | 0 | 384 | 27/384 |
| `∧★` | ExpandBulk | 27 | 0 | 0 | 384 | 27/384 |
| `∧☆` | ExpandWeight | 54 | 0 | 0 | 384 | 54/384 |
| `+` | Componentwise | 0 | 0 | 0 | 384 | 0/512 |
| `-` | Componentwise | 0 | 0 | 0 | 384 | 0/384 |
| `projectCentral` | ExpandBulk + Wedge | 108 | 0 | 0 | 384 | 108/768 |
| `projectCentralAnti` | ContractBulk + Wedge | 135 | 0 | 0 | 384 | 135/768 |
| `projectOrthogonal` | ExpandWeight + Wedge | 135 | 0 | 0 | 384 | 135/768 |
| `projectOrthogonalAnti` | ContractWeight + Wedge | 108 | 0 | 0 | 384 | 108/768 |
| `∧` | Scale | 16 | 0 | 0 | 264 | 16/264 |
| `∙` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `∘` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `/` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `\` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `~` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `~∘` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `★` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `☆` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `-` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `|∙` | NormPart | 8 | 0 | 1 | 136 | 8/304 |
| `|∘` | NormPart | 8 | 0 | 1 | 136 | 8/304 |
| `|∙²` | NormPartSquared | 8 | 0 | 0 | 136 | 8/256 |
| `|∘²` | NormPartSquared | 8 | 0 | 0 | 136 | 8/256 |
| `|` | 2 NormPart | 16 | 0 | 2 | 136 | 16/480 |
| `^∙` | Unitize | 24 | 1 | 1 | 256 | 24/512 |
| `^∘` | Unitize | 24 | 1 | 1 | 256 | 24/512 |
| `^` | Unitize | 24 | 1 | 1 | 256 | 24/512 |
| `⊖` | ProductConstant | 0 | 0 | 0 | 256 | 0/256 |
| `{}` | Permutation | 0 | 0 | 0 | 256 | 0/392 |
| `{}` | Permutation | 0 | 0 | 0 | 256 | 0/392 |
| `∩` | Support | 54 | 0 | 0 | 256 | 162/896 |
| `∪` | SupportAnti | 54 | 0 | 0 | 256 | 162/896 |
| `((n ⟇ m) ⟇ (~∘ n))` | Permutation + 2 Geometric | 384 | 0 | 0 | 384 | – |

## cga5d

This algebra has 5 dimensions, a conformal metric and a 256-byte multivector. The inspector took the
counts on 2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model
207, with nim `14991af742d0833503741fd9a0918133d1bcf8a4`, pga
`7ef9f4dbfaaad9c229feee3787e16f25b612ab63` and flags `-d:release`. The bench ran 5 times on
2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model 207, over
40 rounds of 1024 objects each. Each time is the median of those runs. The allocation gauge was
live.
Gaps: 211. Over 180, met 31, unmeasured 0.

| Id | Measurand | Mul | Div | Bytes | Int | Chk | ns | Status |
|----|-----------|-----|-----|-------|-----|-----|----|--------|
| G104 | wedge | 243/– | 0/– | 768/– | 0/– | 0/– | 65.5/– | met |
| G105 | wedge_anti | 243/– | 0/– | 768/– | 0/– | 0/– | 61.6/– | met |
| G106 | wedge_dot | 1024/– | 0/– | 768/– | 0/– | 0/– | 305.4/– | met |
| G107 | wedge_dot_anti | 1024/– | 0/– | 768/– | 0/– | 0/– | 303.1/– | met |
| G108 | dot | 32/– | 0/– | 768/– | 0/– | 0/– | 13.0/– | met |
| G109 | dot_anti | 32/– | 0/– | 768/– | 0/– | 0/– | 12.6/– | met |
| G110 | contract_bulk | 243/– | 0/– | 768/– | 0/– | 0/– | 61.5/– | met |
| G111 | contract_weight | 243/– | 0/– | 768/– | 0/– | 0/– | 63.0/– | met |
| G112 | expand_bulk | 243/– | 0/– | 768/– | 0/– | 0/– | 69.3/– | met |
| G113 | expand_weight | 243/– | 0/– | 768/– | 0/– | 0/– | 73.2/– | met |
| G114 | add | 0/– | 0/– | 1024/– | 0/– | 0/– | 8.3/– | over |
| G115 | subtract | 0/– | 0/– | 768/– | 0/– | 0/– | 8.3/– | met |
| G116 | project_central | 486/– | 0/– | 1536/– | 1/– | 2/– | 138.1/– | over |
| G117 | project_central_anti | 486/– | 0/– | 1536/– | 1/– | 2/– | 122.8/– | over |
| G118 | project_orthogonal | 486/– | 0/– | 1536/– | 1/– | 2/– | 137.4/– | over |
| G119 | project_orthogonal_anti | 486/– | 0/– | 1536/– | 1/– | 2/– | 124.6/– | over |
| G120 | scale | 32/– | 0/– | 520/– | 0/– | 0/– | 6.7/– | met |
| G121 | bulk | 0/– | 0/– | 512/– | 0/– | 0/– | 14.1/– | met |
| G122 | weight | 0/– | 0/– | 512/– | 0/– | 0/– | 12.2/– | met |
| G123 | complement_right | 0/– | 0/– | 512/– | 0/– | 0/– | 6.5/– | met |
| G124 | complement_left | 0/– | 0/– | 512/– | 0/– | 0/– | 6.5/– | met |
| G125 | reverse | 0/– | 0/– | 512/– | 0/– | 0/– | 10.4/– | met |
| G126 | reverse_anti | 0/– | 0/– | 512/– | 0/– | 0/– | 10.4/– | met |
| G127 | dual_bulk | 0/– | 0/– | 512/– | 0/– | 0/– | 11.9/– | met |
| G128 | dual_weight | 0/– | 0/– | 512/– | 0/– | 0/– | 11.9/– | met |
| G129 | negate | 0/– | 0/– | 512/– | 0/– | 0/– | 6.3/– | met |
| G130 | norm_bulk | 8/– | 0/– | 560/– | 1/– | 1/– | 2.6/– | over |
| G131 | norm_weight | 8/– | 0/– | 560/– | 1/– | 1/– | 2.7/– | over |
| G324 | norm_bulk_squared | 8/– | 0/– | 512/– | 0/– | 0/– | 11.0/– | met |
| G325 | norm_weight_squared | 8/– | 0/– | 512/– | 0/– | 0/– | 9.8/– | met |
| G132 | norm | 16/– | 0/– | 864/– | 2/– | 4/– | 3.8/– | over |
| G133 | normalize_bulk | 40/– | 1/– | 1024/– | 1/– | 1/– | 8.8/– | over |
| G134 | normalize_weight | 40/– | 1/– | 1024/– | 1/– | 1/– | 8.8/– | over |
| G135 | unitize | 40/– | 1/– | 1024/– | 1/– | 1/– | 8.8/– | over |
| G136 | attitude | 0/– | 0/– | 512/– | 0/– | 0/– | 13.6/– | met |
| G137 | select_grade | 0/– | 0/– | 776/– | 0/– | 0/– | 13.9/– | over |
| G138 | select_grade_anti | 0/– | 0/– | 776/– | 0/– | 1/– | 14.6/– | over |
| G139 | select_part | – | – | – | – | – | 1.2/– | met |
| G140 | bulk_flat | 0/– | 0/– | 512/– | 0/– | 0/– | 13.4/– | met |
| G141 | weight_flat | 0/– | 0/– | 512/– | 0/– | 0/– | 13.9/– | met |
| G142 | norm_bulk_flat | 8/– | 0/– | 560/– | 1/– | 1/– | 2.6/– | over |
| G143 | norm_weight_flat | 8/– | 0/– | 560/– | 1/– | 1/– | 2.7/– | over |
| G444 | norm_bulk_flat_squared | 8/– | 0/– | 512/– | 0/– | 0/– | 10.9/– | met |
| G445 | norm_weight_flat_squared | 8/– | 0/– | 512/– | 0/– | 0/– | 9.3/– | met |
| G446 | norm_radius | 32/– | 0/– | 560/– | 1/– | 1/– | 9.1/– | over |
| G447 | norm_radius_squared | 32/– | 0/– | 512/– | 0/– | 0/– | 9.8/– | met |
| G144 | carrier | 0/– | 0/– | 512/– | 0/– | 0/– | 13.0/– | met |
| G145 | carrier_co | 243/– | 0/– | 1280/– | 1/– | 2/– | 52.9/– | over |
| G146 | center | 486/– | 0/– | 1792/– | 2/– | 4/– | 118.6/– | over |
| G147 | container | 243/– | 0/– | 1792/– | 2/– | 3/– | 94.3/– | over |
| G148 | partner | 518/– | 0/– | 20736/– | 6/– | 109/– | 204.6/– | over |
| G149 | wedge_round_point_round_point | 243/20 | 0/0 | 768/160 | 0/0 | 0/0 | 65.9/3.8 | over |
| G150 | wedge_dipole_round_point | 243/30 | 0/0 | 768/200 | 0/0 | 0/0 | 65.6/6.6 | over |
| G151 | wedge_round_point_dipole | 243/30 | 0/0 | 768/200 | 0/0 | 0/0 | 65.5/6.9 | over |
| G152 | wedge_circle_round_point | 243/20 | 0/0 | 768/160 | 0/0 | 0/0 | 66.6/4.9 | over |
| G153 | wedge_round_point_circle | 243/20 | 0/0 | 768/160 | 0/0 | 0/0 | 66.7/5.5 | over |
| G154 | wedge_dipole_dipole | 243/30 | 0/0 | 768/200 | 0/0 | 0/0 | 66.6/7.8 | over |
| G155 | wedge_anti_sphere_sphere | 243/20 | 0/0 | 768/160 | 0/0 | 0/0 | 61.8/4.5 | over |
| G156 | wedge_anti_sphere_circle | 243/30 | 0/0 | 768/200 | 0/0 | 0/0 | 62.9/5.8 | over |
| G157 | wedge_anti_circle_sphere | 243/30 | 0/0 | 768/200 | 0/0 | 0/0 | 64.8/5.7 | over |
| G158 | wedge_anti_circle_circle | 243/30 | 0/0 | 768/200 | 0/0 | 0/0 | 63.1/7.8 | over |
| G159 | wedge_anti_sphere_dipole | 243/20 | 0/0 | 768/160 | 0/0 | 0/0 | 63.3/5.2 | over |
| G160 | wedge_anti_dipole_sphere | 243/20 | 0/0 | 768/160 | 0/0 | 0/0 | 62.0/5.0 | over |
| G161 | dot_round_point_round_point | 32/5 | 0/0 | 768/88 | 0/0 | 0/0 | 13.1/2.0 | over |
| G162 | dot_dipole_dipole | 32/10 | 0/0 | 768/168 | 0/0 | 0/0 | 13.4/4.1 | over |
| G163 | dot_circle_circle | 32/10 | 0/0 | 768/168 | 0/0 | 0/0 | 13.2/4.0 | over |
| G164 | dot_sphere_sphere | 32/5 | 0/0 | 768/88 | 0/0 | 0/0 | 13.1/2.1 | over |
| G165 | dot_anti_round_point_round_point | 32/5 | 0/0 | 768/88 | 0/0 | 0/0 | 12.7/2.1 | over |
| G166 | dot_anti_dipole_dipole | 32/10 | 0/0 | 768/168 | 0/0 | 0/0 | 12.7/4.0 | over |
| G167 | dot_anti_circle_circle | 32/10 | 0/0 | 768/168 | 0/0 | 0/0 | 12.9/4.0 | over |
| G168 | dot_anti_sphere_sphere | 32/5 | 0/0 | 768/88 | 0/0 | 0/0 | 12.9/2.1 | over |
| G169 | complement_right_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 6.5/2.1 | over |
| G170 | complement_left_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 6.5/2.1 | over |
| G171 | reverse_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 10.4/1.9 | over |
| G172 | reverse_anti_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 10.4/1.9 | over |
| G173 | dual_bulk_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 11.9/2.0 | over |
| G174 | dual_weight_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 11.9/2.3 | over |
| G175 | bulk_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 14.1/2.3 | over |
| G176 | weight_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 12.2/2.5 | over |
| G177 | bulk_flat_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 13.4/1.2 | over |
| G178 | weight_flat_round_point | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 13.9/0.9 | over |
| G452 | norm_bulk_round_point | 8/3 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/2.1 | over |
| G453 | norm_weight_round_point | 8/0 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/0.4 | over |
| G454 | norm_bulk_flat_round_point | 8/0 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/0.4 | over |
| G455 | norm_weight_flat_round_point | 8/0 | 0/0 | 560/48 | 1/0 | 1/0 | 2.4/0.4 | over |
| G456 | norm_radius_round_point | 32/5 | 0/0 | 560/56 | 1/0 | 1/0 | 8.9/2.1 | over |
| G457 | norm_bulk_squared_round_point | 8/3 | 0/0 | 512/48 | 0/0 | 0/0 | 11.0/0.8 | over |
| G458 | norm_weight_squared_round_point | 8/1 | 0/0 | 512/48 | 0/0 | 0/0 | 9.7/0.4 | over |
| G459 | norm_bulk_flat_squared_round_point | 8/1 | 0/0 | 512/48 | 0/0 | 0/0 | 10.9/0.7 | over |
| G460 | norm_weight_flat_squared_round_point | 8/0 | 0/0 | 512/48 | 0/0 | 0/0 | 9.2/0.4 | over |
| G461 | norm_radius_squared_round_point | 32/5 | 0/0 | 512/48 | 0/0 | 0/0 | 9.9/1.1 | over |
| G179 | attitude_round_point | 0/0 | 0/0 | 512/48 | 0/0 | 0/0 | 13.6/0.4 | over |
| G180 | carrier_round_point | 0/0 | 0/0 | 512/72 | 0/0 | 0/0 | 13.0/0.9 | over |
| G181 | carrier_co_round_point | 243/0 | 0/0 | 1280/48 | 1/0 | 2/0 | 52.6/0.4 | over |
| G182 | center_round_point | 486/5 | 0/0 | 1792/80 | 2/0 | 4/0 | 118.8/1.4 | over |
| G183 | container_round_point | 243/8 | 0/0 | 1792/80 | 2/0 | 3/0 | 94.4/2.0 | over |
| G184 | partner_round_point | 518/10 | 0/0 | 20736/80 | 6/0 | 109/0 | 206.2/2.0 | over |
| G185 | complement_right_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 6.5/2.0 | over |
| G186 | complement_left_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 6.6/2.0 | over |
| G187 | reverse_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 10.4/3.3 | over |
| G188 | reverse_anti_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 10.4/3.2 | over |
| G189 | dual_bulk_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 11.9/4.3 | over |
| G190 | dual_weight_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 11.9/4.2 | over |
| G191 | bulk_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 14.1/3.6 | over |
| G192 | weight_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 12.2/4.9 | over |
| G193 | bulk_flat_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 13.4/3.2 | over |
| G194 | weight_flat_dipole | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 13.9/4.4 | over |
| G462 | norm_bulk_dipole | 8/3 | 0/0 | 560/88 | 1/0 | 1/0 | 2.5/2.1 | over |
| G463 | norm_weight_dipole | 8/3 | 0/0 | 560/88 | 1/0 | 1/0 | 2.5/2.1 | over |
| G464 | norm_bulk_flat_dipole | 8/3 | 0/0 | 560/88 | 1/0 | 1/0 | 2.5/2.1 | over |
| G465 | norm_weight_flat_dipole | 8/0 | 0/0 | 560/88 | 1/0 | 1/0 | 2.5/0.6 | over |
| G466 | norm_radius_dipole | 32/8 | 0/0 | 560/96 | 1/0 | 1/0 | 9.0/2.7 | over |
| G467 | norm_bulk_squared_dipole | 8/3 | 0/0 | 512/88 | 0/0 | 0/0 | 11.0/0.9 | over |
| G468 | norm_weight_squared_dipole | 8/3 | 0/0 | 512/88 | 0/0 | 0/0 | 9.7/0.9 | over |
| G469 | norm_bulk_flat_squared_dipole | 8/3 | 0/0 | 512/88 | 0/0 | 0/0 | 10.9/0.9 | over |
| G470 | norm_weight_flat_squared_dipole | 8/1 | 0/0 | 512/88 | 0/0 | 0/0 | 9.2/0.6 | over |
| G471 | norm_radius_squared_dipole | 32/8 | 0/0 | 512/88 | 0/0 | 0/0 | 9.8/2.4 | over |
| G195 | attitude_dipole | 0/0 | 0/0 | 512/120 | 0/0 | 0/0 | 13.5/2.4 | over |
| G196 | carrier_dipole | 0/0 | 0/0 | 512/128 | 0/0 | 0/0 | 13.0/1.5 | over |
| G197 | carrier_co_dipole | 243/0 | 0/0 | 1280/112 | 1/0 | 2/0 | 52.8/1.3 | over |
| G198 | center_dipole | 486/16 | 0/0 | 1792/120 | 2/0 | 4/0 | 116.6/3.5 | over |
| G199 | container_dipole | 243/18 | 0/0 | 1792/120 | 2/0 | 3/0 | 95.3/3.8 | over |
| G200 | partner_dipole | 518/29 | 0/0 | 20736/160 | 6/0 | 109/0 | 215.1/4.8 | over |
| G201 | complement_right_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 6.5/2.0 | over |
| G202 | complement_left_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 6.6/2.0 | over |
| G203 | reverse_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 10.4/3.2 | over |
| G204 | reverse_anti_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 10.4/3.2 | over |
| G205 | dual_bulk_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 11.9/3.2 | over |
| G206 | dual_weight_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 11.9/2.2 | over |
| G207 | bulk_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 14.1/4.5 | over |
| G208 | weight_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 12.2/4.9 | over |
| G209 | bulk_flat_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 13.4/4.5 | over |
| G210 | weight_flat_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 13.9/3.6 | over |
| G472 | norm_bulk_circle | 8/0 | 0/0 | 560/88 | 1/0 | 1/0 | 2.6/0.6 | over |
| G473 | norm_weight_circle | 8/3 | 0/0 | 560/88 | 1/0 | 1/0 | 2.7/2.1 | over |
| G474 | norm_bulk_flat_circle | 8/3 | 0/0 | 560/88 | 1/0 | 1/0 | 2.6/2.1 | over |
| G475 | norm_weight_flat_circle | 8/3 | 0/0 | 560/88 | 1/0 | 1/0 | 2.6/2.1 | over |
| G476 | norm_radius_circle | 32/8 | 0/0 | 560/96 | 1/0 | 1/0 | 9.7/2.8 | over |
| G477 | norm_bulk_squared_circle | 8/1 | 0/0 | 512/88 | 0/0 | 0/0 | 11.0/0.6 | over |
| G478 | norm_weight_squared_circle | 8/3 | 0/0 | 512/88 | 0/0 | 0/0 | 9.7/0.9 | over |
| G479 | norm_bulk_flat_squared_circle | 8/3 | 0/0 | 512/88 | 0/0 | 0/0 | 10.9/0.9 | over |
| G480 | norm_weight_flat_squared_circle | 8/3 | 0/0 | 512/88 | 0/0 | 0/0 | 9.3/0.9 | over |
| G481 | norm_radius_squared_circle | 32/8 | 0/0 | 512/88 | 0/0 | 0/0 | 9.9/2.4 | over |
| G211 | attitude_circle | 0/0 | 0/0 | 512/160 | 0/0 | 0/0 | 13.5/4.9 | over |
| G212 | carrier_circle | 0/0 | 0/0 | 512/112 | 0/0 | 0/0 | 13.0/1.2 | over |
| G213 | carrier_co_circle | 243/0 | 0/0 | 1280/128 | 1/0 | 2/0 | 53.1/2.5 | over |
| G214 | center_circle | 486/18 | 0/0 | 1792/120 | 2/0 | 4/0 | 119.3/3.8 | over |
| G215 | container_circle | 243/16 | 0/0 | 1792/120 | 2/0 | 3/0 | 93.5/3.3 | over |
| G216 | partner_circle | 518/29 | 0/0 | 20736/160 | 6/0 | 109/0 | 213.7/4.9 | over |
| G217 | complement_right_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 6.5/1.9 | over |
| G218 | complement_left_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 6.5/1.9 | over |
| G219 | reverse_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 10.4/1.9 | over |
| G220 | reverse_anti_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 10.4/1.9 | over |
| G221 | dual_bulk_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 11.9/1.3 | over |
| G222 | dual_weight_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 11.9/1.2 | over |
| G223 | bulk_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 14.1/0.9 | over |
| G224 | weight_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 12.2/2.6 | over |
| G225 | bulk_flat_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 13.4/1.2 | over |
| G226 | weight_flat_sphere | 0/0 | 0/0 | 512/80 | 0/0 | 0/0 | 13.9/2.3 | over |
| G482 | norm_bulk_sphere | 8/0 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/0.4 | over |
| G483 | norm_weight_sphere | 8/0 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/0.7 | over |
| G484 | norm_bulk_flat_sphere | 8/0 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/0.4 | over |
| G485 | norm_weight_flat_sphere | 8/3 | 0/0 | 560/48 | 1/0 | 1/0 | 2.5/2.1 | over |
| G486 | norm_radius_sphere | 32/5 | 0/0 | 560/56 | 1/0 | 1/0 | 9.1/2.1 | over |
| G487 | norm_bulk_squared_sphere | 8/0 | 0/0 | 512/48 | 0/0 | 0/0 | 10.8/0.4 | over |
| G488 | norm_weight_squared_sphere | 8/1 | 0/0 | 512/48 | 0/0 | 0/0 | 9.7/0.4 | over |
| G489 | norm_bulk_flat_squared_sphere | 8/1 | 0/0 | 512/48 | 0/0 | 0/0 | 10.9/0.4 | over |
| G490 | norm_weight_flat_squared_sphere | 8/3 | 0/0 | 512/48 | 0/0 | 0/0 | 9.3/0.8 | over |
| G491 | norm_radius_squared_sphere | 32/5 | 0/0 | 512/48 | 0/0 | 0/0 | 9.8/1.1 | over |
| G227 | attitude_sphere | 0/0 | 0/0 | 512/120 | 0/0 | 0/0 | 13.5/3.7 | over |
| G228 | carrier_sphere | 0/0 | 0/0 | 512/48 | 0/0 | 0/0 | 13.0/0.4 | over |
| G229 | carrier_co_sphere | 243/0 | 0/0 | 1280/72 | 1/0 | 2/0 | 52.5/0.9 | over |
| G230 | center_sphere | 486/8 | 0/0 | 1792/80 | 2/0 | 4/0 | 119.0/2.0 | over |
| G231 | container_sphere | 243/5 | 0/0 | 1792/80 | 2/0 | 3/0 | 95.3/1.9 | over |
| G232 | partner_sphere | 518/10 | 0/0 | 20736/80 | 6/0 | 109/0 | 211.4/2.0 | over |
| G522 | bulk_point_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 14.1/0.4 | over |
| G523 | weight_point_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 12.2/0.4 | over |
| G524 | bulk_flat_point_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 13.4/0.9 | over |
| G525 | weight_flat_point_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 13.9/0.9 | over |
| G526 | norm_bulk_point_flat | 8/0 | 0/0 | 560/40 | 1/0 | 1/0 | 2.5/0.4 | over |
| G527 | norm_weight_point_flat | 8/0 | 0/0 | 560/40 | 1/0 | 1/0 | 2.5/0.4 | over |
| G528 | norm_bulk_flat_point_flat | 8/3 | 0/0 | 560/40 | 1/0 | 1/0 | 2.6/2.1 | over |
| G529 | norm_weight_flat_point_flat | 8/0 | 0/0 | 560/40 | 1/0 | 1/0 | 2.5/0.7 | over |
| G530 | norm_bulk_squared_point_flat | 8/0 | 0/0 | 512/40 | 0/0 | 0/0 | 11.0/0.4 | over |
| G531 | norm_weight_squared_point_flat | 8/0 | 0/0 | 512/40 | 0/0 | 0/0 | 9.8/0.7 | over |
| G532 | norm_bulk_flat_squared_point_flat | 8/3 | 0/0 | 512/40 | 0/0 | 0/0 | 10.9/0.7 | over |
| G533 | norm_weight_flat_squared_point_flat | 8/1 | 0/0 | 512/40 | 0/0 | 0/0 | 9.3/0.7 | over |
| G534 | bulk_line_flat | 0/0 | 0/0 | 512/96 | 0/0 | 0/0 | 14.1/0.9 | over |
| G535 | weight_line_flat | 0/0 | 0/0 | 512/96 | 0/0 | 0/0 | 12.2/0.9 | over |
| G536 | bulk_flat_line_flat | 0/0 | 0/0 | 512/96 | 0/0 | 0/0 | 13.4/2.6 | over |
| G537 | weight_flat_line_flat | 0/0 | 0/0 | 512/96 | 0/0 | 0/0 | 13.9/2.5 | over |
| G538 | norm_bulk_line_flat | 8/0 | 0/0 | 560/56 | 1/0 | 1/0 | 2.5/0.7 | over |
| G539 | norm_weight_line_flat | 8/0 | 0/0 | 560/56 | 1/0 | 1/0 | 2.4/0.4 | over |
| G540 | norm_bulk_flat_line_flat | 8/3 | 0/0 | 560/56 | 1/0 | 1/0 | 2.5/2.1 | over |
| G541 | norm_weight_flat_line_flat | 8/3 | 0/0 | 560/56 | 1/0 | 1/0 | 2.5/2.1 | over |
| G542 | norm_bulk_squared_line_flat | 8/0 | 0/0 | 512/56 | 0/0 | 0/0 | 11.0/0.4 | over |
| G543 | norm_weight_squared_line_flat | 8/0 | 0/0 | 512/56 | 0/0 | 0/0 | 9.7/0.7 | over |
| G544 | norm_bulk_flat_squared_line_flat | 8/3 | 0/0 | 512/56 | 0/0 | 0/0 | 10.9/0.9 | over |
| G545 | norm_weight_flat_squared_line_flat | 8/3 | 0/0 | 512/56 | 0/0 | 0/0 | 9.3/0.9 | over |
| G546 | bulk_plane_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 14.1/0.4 | over |
| G547 | weight_plane_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 12.2/0.4 | over |
| G548 | bulk_flat_plane_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 13.4/0.9 | over |
| G549 | weight_flat_plane_flat | 0/0 | 0/0 | 512/64 | 0/0 | 0/0 | 13.9/0.9 | over |
| G550 | norm_bulk_plane_flat | 8/0 | 0/0 | 560/40 | 1/0 | 1/0 | 2.5/0.7 | over |
| G551 | norm_weight_plane_flat | 8/0 | 0/0 | 560/40 | 1/0 | 1/0 | 2.6/0.4 | over |
| G552 | norm_bulk_flat_plane_flat | 8/0 | 0/0 | 560/40 | 1/0 | 1/0 | 2.7/0.4 | over |
| G553 | norm_weight_flat_plane_flat | 8/3 | 0/0 | 560/40 | 1/0 | 1/0 | 2.7/2.1 | over |
| G554 | norm_bulk_squared_plane_flat | 8/0 | 0/0 | 512/40 | 0/0 | 0/0 | 11.1/0.4 | over |
| G555 | norm_weight_squared_plane_flat | 8/0 | 0/0 | 512/40 | 0/0 | 0/0 | 9.8/0.4 | over |
| G556 | norm_bulk_flat_squared_plane_flat | 8/1 | 0/0 | 512/40 | 0/0 | 0/0 | 10.9/0.7 | over |
| G557 | norm_weight_flat_squared_plane_flat | 8/3 | 0/0 | 512/40 | 0/0 | 0/0 | 9.3/0.7 | over |

### Multivector lower bound

| Op | Shape | Mul | Div | Roots | Bytes | Library mul/bytes |
|----|-------|-----|-----|-------|-------|-------------------|
| `∧` | Wedge | 243 | 0 | 0 | 768 | 243/768 |
| `∨` | Wedge | 243 | 0 | 0 | 768 | 243/768 |
| `⟑` | Geometric | 1024 | 0 | 0 | 768 | 1024/768 |
| `⟇` | Geometric | 1024 | 0 | 0 | 768 | 1024/768 |
| `∙` | FormScalar | 32 | 0 | 0 | 520 | 32/768 |
| `∘` | FormScalar | 32 | 0 | 0 | 520 | 32/768 |
| `∨★` | ContractBulk | 243 | 0 | 0 | 768 | 243/768 |
| `∨☆` | ContractWeight | 243 | 0 | 0 | 768 | 243/768 |
| `∧★` | ExpandBulk | 243 | 0 | 0 | 768 | 243/768 |
| `∧☆` | ExpandWeight | 243 | 0 | 0 | 768 | 243/768 |
| `+` | Componentwise | 0 | 0 | 0 | 768 | 0/1024 |
| `-` | Componentwise | 0 | 0 | 0 | 768 | 0/768 |
| `projectCentral` | ExpandBulk + Wedge | 486 | 0 | 0 | 768 | 486/1536 |
| `projectCentralAnti` | ContractBulk + Wedge | 486 | 0 | 0 | 768 | 486/1536 |
| `projectOrthogonal` | ExpandWeight + Wedge | 486 | 0 | 0 | 768 | 486/1536 |
| `projectOrthogonalAnti` | ContractWeight + Wedge | 486 | 0 | 0 | 768 | 486/1536 |
| `∧` | Scale | 32 | 0 | 0 | 520 | 32/520 |
| `∙` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `∘` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `/` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `\` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `~` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `~∘` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `★` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `☆` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `-` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `|∙` | NormPart | 8 | 0 | 1 | 264 | 8/560 |
| `|∘` | NormPart | 8 | 0 | 1 | 264 | 8/560 |
| `|∙²` | NormPartSquared | 8 | 0 | 0 | 264 | 8/512 |
| `|∘²` | NormPartSquared | 8 | 0 | 0 | 264 | 8/512 |
| `|` | 2 NormPart | 16 | 0 | 2 | 264 | 16/864 |
| `^∙` | Unitize | 40 | 1 | 1 | 512 | 40/1024 |
| `^∘` | Unitize | 40 | 1 | 1 | 512 | 40/1024 |
| `^` | Unitize | 40 | 1 | 1 | 512 | 40/1024 |
| `⊖` | ProductConstant | 0 | 0 | 0 | 512 | 0/512 |
| `{}` | Permutation | 0 | 0 | 0 | 512 | 0/776 |
| `{}` | Permutation | 0 | 0 | 0 | 512 | 0/776 |
| `■` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `□` | Permutation | 0 | 0 | 0 | 512 | 0/512 |
| `|■` | NormPart | 8 | 0 | 1 | 264 | 8/560 |
| `|□` | NormPart | 8 | 0 | 1 | 264 | 8/560 |
| `|■²` | NormPartSquared | 8 | 0 | 0 | 264 | 8/512 |
| `|□²` | NormPartSquared | 8 | 0 | 0 | 264 | 8/512 |
| `|⊘` | Norm | 32 | 0 | 1 | 264 | 32/560 |
| `|⊘²` | NormSquared | 32 | 0 | 0 | 264 | 32/512 |
| `⊟` | ProductConstant | 0 | 0 | 0 | 512 | 0/512 |
| `⊞` | ProductConstant | 0 | 0 | 0 | 512 | 243/1280 |
| `⊙` | Center | 162 | 0 | 0 | 512 | 486/1792 |
| `⊡` | Container | 162 | 0 | 0 | 512 | 243/1792 |
| `⊛` | Permutation + Container + JoinCarrier | 324 | 0 | 0 | 512 | 518/20736 |

## rga3d

This algebra has 3 dimensions, a rigid metric and a 64-byte multivector. The inspector took the
counts on 2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model
207, with nim `14991af742d0833503741fd9a0918133d1bcf8a4`, pga
`7ef9f4dbfaaad9c229feee3787e16f25b612ab63` and flags `-d:release`. The bench ran 5 times on
2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model 207, over
40 rounds of 1024 objects each. Each time is the median of those runs. The allocation gauge was
live.
Gaps: 88. Over 63, met 25, unmeasured 0.

| Id | Measurand | Mul | Div | Bytes | Int | Chk | ns | Status |
|----|-----------|-----|-----|-------|-----|-----|----|--------|
| G233 | wedge | 27/– | 0/– | 192/– | 0/– | 0/– | 6.2/– | met |
| G234 | wedge_anti | 27/– | 0/– | 192/– | 0/– | 0/– | 6.2/– | met |
| G235 | wedge_dot | 48/– | 0/– | 192/– | 0/– | 0/– | 10.9/– | met |
| G236 | wedge_dot_anti | 48/– | 0/– | 192/– | 0/– | 0/– | 11.0/– | met |
| G237 | dot | 4/– | 0/– | 192/– | 0/– | 0/– | 2.5/– | met |
| G238 | dot_anti | 4/– | 0/– | 192/– | 0/– | 0/– | 2.2/– | met |
| G239 | contract_bulk | 18/– | 0/– | 192/– | 0/– | 0/– | 4.2/– | met |
| G240 | contract_weight | 9/– | 0/– | 192/– | 0/– | 0/– | 3.2/– | met |
| G241 | expand_bulk | 9/– | 0/– | 192/– | 0/– | 0/– | 3.1/– | met |
| G242 | expand_weight | 18/– | 0/– | 192/– | 0/– | 0/– | 4.3/– | met |
| G243 | add | 0/– | 0/– | 256/– | 0/– | 0/– | 1.9/– | over |
| G244 | subtract | 0/– | 0/– | 192/– | 0/– | 0/– | 1.9/– | met |
| G245 | project_central | 36/– | 0/– | 384/– | 1/– | 2/– | 8.2/– | over |
| G246 | project_central_anti | 45/– | 0/– | 384/– | 1/– | 2/– | 10.3/– | over |
| G247 | project_orthogonal | 45/– | 0/– | 384/– | 1/– | 2/– | 10.6/– | over |
| G248 | project_orthogonal_anti | 36/– | 0/– | 384/– | 1/– | 2/– | 8.1/– | over |
| G249 | scale | 8/– | 0/– | 136/– | 0/– | 0/– | 2.0/– | met |
| G250 | bulk | 0/– | 0/– | 128/– | 0/– | 0/– | 1.8/– | met |
| G251 | weight | 0/– | 0/– | 128/– | 0/– | 0/– | 1.8/– | met |
| G252 | complement_right | 0/– | 0/– | 128/– | 0/– | 0/– | 2.1/– | met |
| G253 | complement_left | 0/– | 0/– | 128/– | 0/– | 0/– | 2.1/– | met |
| G254 | reverse | 0/– | 0/– | 128/– | 0/– | 0/– | 1.6/– | met |
| G255 | reverse_anti | 0/– | 0/– | 128/– | 0/– | 0/– | 1.6/– | met |
| G256 | dual_bulk | 0/– | 0/– | 128/– | 0/– | 0/– | 1.8/– | met |
| G257 | dual_weight | 0/– | 0/– | 128/– | 0/– | 0/– | 1.8/– | met |
| G258 | negate | 0/– | 0/– | 128/– | 0/– | 0/– | 1.6/– | met |
| G259 | norm_bulk | 4/– | 0/– | 176/– | 1/– | 1/– | 2.1/– | over |
| G260 | norm_weight | 4/– | 0/– | 176/– | 1/– | 1/– | 2.1/– | over |
| G326 | norm_bulk_squared | 4/– | 0/– | 128/– | 0/– | 0/– | 2.1/– | met |
| G327 | norm_weight_squared | 4/– | 0/– | 128/– | 0/– | 0/– | 1.8/– | met |
| G261 | norm | 8/– | 0/– | 288/– | 2/– | 4/– | 2.1/– | over |
| G262 | normalize_bulk | 12/– | 1/– | 256/– | 1/– | 1/– | 3.8/– | over |
| G263 | normalize_weight | 12/– | 1/– | 256/– | 1/– | 1/– | 3.8/– | over |
| G264 | unitize | 12/– | 1/– | 256/– | 1/– | 1/– | 3.8/– | over |
| G265 | attitude | 0/– | 0/– | 128/– | 0/– | 0/– | 1.8/– | met |
| G266 | select_grade | 0/– | 0/– | 200/– | 0/– | 0/– | 4.0/– | over |
| G267 | select_grade_anti | 0/– | 0/– | 200/– | 0/– | 1/– | 4.3/– | over |
| G268 | select_part | – | – | – | – | – | 0.6/– | met |
| G269 | support | 54/– | 0/– | 448/– | 2/– | 3/– | 8.7/– | over |
| G270 | support_anti | 54/– | 0/– | 448/– | 2/– | 3/– | 9.2/– | over |
| G330 | wedge_point_point | 27/6 | 0/0 | 192/72 | 0/0 | 0/0 | 6.2/2.1 | over |
| G331 | wedge_point_line | 27/3 | 0/0 | 192/56 | 0/0 | 0/0 | 6.2/1.6 | over |
| G332 | wedge_line_point | 27/3 | 0/0 | 192/56 | 0/0 | 0/0 | 6.2/1.7 | over |
| G333 | wedge_anti_line_line | 27/6 | 0/0 | 192/72 | 0/0 | 0/0 | 6.2/1.8 | over |
| G334 | wedge_anti_point_line | 27/3 | 0/0 | 192/56 | 0/0 | 0/0 | 6.3/1.5 | over |
| G335 | wedge_anti_line_point | 27/3 | 0/0 | 192/56 | 0/0 | 0/0 | 6.2/1.7 | over |
| G336 | dot_point_point | 4/2 | 0/0 | 192/56 | 0/0 | 0/0 | 2.5/1.3 | over |
| G337 | dot_line_line | 4/1 | 0/0 | 192/56 | 0/0 | 0/0 | 2.5/1.0 | over |
| G338 | dot_anti_point_point | 4/1 | 0/0 | 192/56 | 0/0 | 0/0 | 2.2/1.0 | over |
| G339 | dot_anti_line_line | 4/2 | 0/0 | 192/56 | 0/0 | 0/0 | 2.2/1.3 | over |
| G340 | wedge_dot_anti_motor_motor | 48/12 | 0/0 | 192/96 | 0/0 | 0/0 | 11.0/2.9 | over |
| G341 | transform_point_motor | –/14 | –/0 | –/80 | –/0 | –/0 | 22.4/4.0 | over |
| G342 | transform_line_motor | –/14 | –/0 | –/80 | –/0 | –/0 | 22.4/3.7 | over |
| G343 | project_orthogonal_point_line | 45/10 | 0/0 | 384/72 | 1/0 | 2/0 | 10.6/2.5 | over |
| G344 | support_line | 54/4 | 0/0 | 448/48 | 2/0 | 3/0 | 8.7/1.0 | over |
| G345 | support_anti_point | 54/4 | 0/0 | 448/48 | 2/0 | 3/0 | 9.2/1.0 | over |
| G346 | reverse_anti_motor | 0/0 | 0/0 | 128/64 | 0/0 | 0/0 | 1.6/0.9 | over |
| G347 | unitize_motor | 12/6 | 1/1 | 256/64 | 1/0 | 1/0 | 3.2/3.1 | over |
| G348 | norm_weight_motor | 4/2 | 0/0 | 176/40 | 1/0 | 1/0 | 1.8/1.7 | over |
| G349 | norm_bulk_motor | 4/2 | 0/0 | 176/40 | 1/0 | 1/0 | 2.1/2.1 | over |
| G350 | complement_right_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 2.1/0.8 | over |
| G351 | complement_left_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 2.1/0.8 | over |
| G352 | reverse_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.6/0.8 | over |
| G353 | reverse_anti_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.6/0.8 | over |
| G354 | dual_bulk_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.8 | over |
| G355 | dual_weight_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.7 | over |
| G356 | bulk_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.8 | over |
| G357 | weight_point | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.7 | over |
| G358 | norm_bulk_point | 4/2 | 0/0 | 176/32 | 1/0 | 1/0 | 2.1/2.1 | over |
| G359 | norm_weight_point | 4/0 | 0/0 | 176/32 | 1/0 | 1/0 | 2.1/0.4 | over |
| G360 | norm_bulk_squared_point | 4/2 | 0/0 | 128/32 | 0/0 | 0/0 | 2.1/0.7 | over |
| G361 | norm_weight_squared_point | 4/1 | 0/0 | 128/32 | 0/0 | 0/0 | 1.8/0.4 | over |
| G362 | unitize_point | 12/3 | 1/1 | 256/48 | 1/0 | 1/0 | 3.8/1.4 | over |
| G363 | attitude_point | 0/0 | 0/0 | 128/32 | 0/0 | 0/0 | 1.8/0.4 | over |
| G364 | complement_right_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 2.1/0.8 | over |
| G365 | complement_left_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 2.1/0.8 | over |
| G366 | reverse_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.6/0.8 | over |
| G367 | reverse_anti_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.6/0.8 | over |
| G368 | dual_bulk_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.7 | over |
| G369 | dual_weight_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.8 | over |
| G370 | bulk_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.7 | over |
| G371 | weight_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.8 | over |
| G372 | norm_bulk_line | 4/0 | 0/0 | 176/32 | 1/0 | 1/0 | 2.1/0.4 | over |
| G373 | norm_weight_line | 4/2 | 0/0 | 176/32 | 1/0 | 1/0 | 2.1/2.1 | over |
| G374 | norm_bulk_squared_line | 4/1 | 0/0 | 128/32 | 0/0 | 0/0 | 2.1/0.4 | over |
| G375 | norm_weight_squared_line | 4/2 | 0/0 | 128/32 | 0/0 | 0/0 | 1.8/0.7 | over |
| G376 | unitize_line | 12/5 | 1/1 | 256/48 | 1/0 | 1/0 | 3.8/3.5 | over |
| G377 | attitude_line | 0/0 | 0/0 | 128/48 | 0/0 | 0/0 | 1.8/0.8 | over |

### Multivector lower bound

| Op | Shape | Mul | Div | Roots | Bytes | Library mul/bytes |
|----|-------|-----|-----|-------|-------|-------------------|
| `∧` | Wedge | 27 | 0 | 0 | 192 | 27/192 |
| `∨` | Wedge | 27 | 0 | 0 | 192 | 27/192 |
| `⟑` | Geometric | 48 | 0 | 0 | 192 | 48/192 |
| `⟇` | Geometric | 48 | 0 | 0 | 192 | 48/192 |
| `∙` | FormScalar | 4 | 0 | 0 | 136 | 4/192 |
| `∘` | FormScalar | 4 | 0 | 0 | 136 | 4/192 |
| `∨★` | ContractBulk | 18 | 0 | 0 | 192 | 18/192 |
| `∨☆` | ContractWeight | 9 | 0 | 0 | 192 | 9/192 |
| `∧★` | ExpandBulk | 9 | 0 | 0 | 192 | 9/192 |
| `∧☆` | ExpandWeight | 18 | 0 | 0 | 192 | 18/192 |
| `+` | Componentwise | 0 | 0 | 0 | 192 | 0/256 |
| `-` | Componentwise | 0 | 0 | 0 | 192 | 0/192 |
| `projectCentral` | ExpandBulk + Wedge | 36 | 0 | 0 | 192 | 36/384 |
| `projectCentralAnti` | ContractBulk + Wedge | 45 | 0 | 0 | 192 | 45/384 |
| `projectOrthogonal` | ExpandWeight + Wedge | 45 | 0 | 0 | 192 | 45/384 |
| `projectOrthogonalAnti` | ContractWeight + Wedge | 36 | 0 | 0 | 192 | 36/384 |
| `∧` | Scale | 8 | 0 | 0 | 136 | 8/136 |
| `∙` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `∘` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `/` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `\` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `~` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `~∘` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `★` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `☆` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `-` | Permutation | 0 | 0 | 0 | 128 | 0/128 |
| `|∙` | NormPart | 4 | 0 | 1 | 72 | 4/176 |
| `|∘` | NormPart | 4 | 0 | 1 | 72 | 4/176 |
| `|∙²` | NormPartSquared | 4 | 0 | 0 | 72 | 4/128 |
| `|∘²` | NormPartSquared | 4 | 0 | 0 | 72 | 4/128 |
| `|` | 2 NormPart | 8 | 0 | 2 | 72 | 8/288 |
| `^∙` | Unitize | 12 | 1 | 1 | 128 | 12/256 |
| `^∘` | Unitize | 12 | 1 | 1 | 128 | 12/256 |
| `^` | Unitize | 12 | 1 | 1 | 128 | 12/256 |
| `⊖` | ProductConstant | 0 | 0 | 0 | 128 | 0/128 |
| `{}` | Permutation | 0 | 0 | 0 | 128 | 0/200 |
| `{}` | Permutation | 0 | 0 | 0 | 128 | 0/200 |
| `∩` | Support | 18 | 0 | 0 | 128 | 54/448 |
| `∪` | SupportAnti | 18 | 0 | 0 | 128 | 54/448 |
| `((n ⟇ m) ⟇ (~∘ n))` | Permutation + 2 Geometric | 96 | 0 | 0 | 192 | – |

## cga4d

This algebra has 4 dimensions, a conformal metric and a 128-byte multivector. The inspector took the
counts on 2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model
207, with nim `14991af742d0833503741fd9a0918133d1bcf8a4`, pga
`7ef9f4dbfaaad9c229feee3787e16f25b612ab63` and flags `-d:release`. The bench ran 5 times on
2026-11-30, on linux amd64, 4 cores, Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model 207, over
40 rounds of 1024 objects each. Each time is the median of those runs. The allocation gauge was
live.
Gaps: 171. Over 140, met 31, unmeasured 0.

| Id | Measurand | Mul | Div | Bytes | Int | Chk | ns | Status |
|----|-----------|-----|-----|-------|-----|-----|----|--------|
| G271 | wedge | 81/– | 0/– | 384/– | 0/– | 0/– | 20.0/– | met |
| G272 | wedge_anti | 81/– | 0/– | 384/– | 0/– | 0/– | 18.4/– | met |
| G273 | wedge_dot | 256/– | 0/– | 384/– | 0/– | 0/– | 61.9/– | met |
| G274 | wedge_dot_anti | 256/– | 0/– | 384/– | 0/– | 0/– | 62.8/– | met |
| G275 | dot | 16/– | 0/– | 384/– | 0/– | 0/– | 7.3/– | met |
| G276 | dot_anti | 16/– | 0/– | 384/– | 0/– | 0/– | 6.8/– | met |
| G277 | contract_bulk | 81/– | 0/– | 384/– | 0/– | 0/– | 18.3/– | met |
| G278 | contract_weight | 81/– | 0/– | 384/– | 0/– | 0/– | 18.9/– | met |
| G279 | expand_bulk | 81/– | 0/– | 384/– | 0/– | 0/– | 21.1/– | met |
| G280 | expand_weight | 81/– | 0/– | 384/– | 0/– | 0/– | 20.8/– | met |
| G281 | add | 0/– | 0/– | 512/– | 0/– | 0/– | 4.0/– | over |
| G282 | subtract | 0/– | 0/– | 384/– | 0/– | 0/– | 4.0/– | met |
| G283 | project_central | 162/– | 0/– | 768/– | 1/– | 2/– | 39.6/– | over |
| G284 | project_central_anti | 162/– | 0/– | 768/– | 1/– | 2/– | 38.0/– | over |
| G285 | project_orthogonal | 162/– | 0/– | 768/– | 1/– | 2/– | 39.9/– | over |
| G286 | project_orthogonal_anti | 162/– | 0/– | 768/– | 1/– | 2/– | 38.4/– | over |
| G287 | scale | 16/– | 0/– | 264/– | 0/– | 0/– | 5.5/– | met |
| G288 | bulk | 0/– | 0/– | 256/– | 0/– | 0/– | 7.1/– | met |
| G289 | weight | 0/– | 0/– | 256/– | 0/– | 0/– | 4.2/– | met |
| G290 | complement_right | 0/– | 0/– | 256/– | 0/– | 0/– | 3.7/– | met |
| G291 | complement_left | 0/– | 0/– | 256/– | 0/– | 0/– | 6.1/– | met |
| G292 | reverse | 0/– | 0/– | 256/– | 0/– | 0/– | 6.2/– | met |
| G293 | reverse_anti | 0/– | 0/– | 256/– | 0/– | 0/– | 3.5/– | met |
| G294 | dual_bulk | 0/– | 0/– | 256/– | 0/– | 0/– | 3.8/– | met |
| G295 | dual_weight | 0/– | 0/– | 256/– | 0/– | 0/– | 3.8/– | met |
| G296 | negate | 0/– | 0/– | 256/– | 0/– | 0/– | 3.2/– | met |
| G297 | norm_bulk | 4/– | 0/– | 304/– | 1/– | 1/– | 2.1/– | over |
| G298 | norm_weight | 4/– | 0/– | 304/– | 1/– | 1/– | 2.1/– | over |
| G328 | norm_bulk_squared | 4/– | 0/– | 256/– | 0/– | 0/– | 7.0/– | met |
| G329 | norm_weight_squared | 4/– | 0/– | 256/– | 0/– | 0/– | 5.1/– | met |
| G299 | norm | 8/– | 0/– | 480/– | 2/– | 4/– | 2.1/– | over |
| G300 | normalize_bulk | 20/– | 1/– | 512/– | 1/– | 1/– | 4.6/– | over |
| G301 | normalize_weight | 20/– | 1/– | 512/– | 1/– | 1/– | 4.7/– | over |
| G302 | unitize | 20/– | 1/– | 512/– | 1/– | 1/– | 4.7/– | over |
| G303 | attitude | 0/– | 0/– | 256/– | 0/– | 0/– | 6.4/– | met |
| G304 | select_grade | 0/– | 0/– | 392/– | 0/– | 0/– | 13.9/– | over |
| G305 | select_grade_anti | 0/– | 0/– | 392/– | 0/– | 1/– | 15.1/– | over |
| G306 | select_part | – | – | – | – | – | 0.9/– | met |
| G307 | bulk_flat | 0/– | 0/– | 256/– | 0/– | 0/– | 6.5/– | met |
| G308 | weight_flat | 0/– | 0/– | 256/– | 0/– | 0/– | 6.3/– | met |
| G309 | norm_bulk_flat | 4/– | 0/– | 304/– | 1/– | 1/– | 2.1/– | over |
| G310 | norm_weight_flat | 4/– | 0/– | 304/– | 1/– | 1/– | 2.1/– | over |
| G448 | norm_bulk_flat_squared | 4/– | 0/– | 256/– | 0/– | 0/– | 6.9/– | met |
| G449 | norm_weight_flat_squared | 4/– | 0/– | 256/– | 0/– | 0/– | 5.1/– | met |
| G450 | norm_radius | 16/– | 0/– | 304/– | 1/– | 1/– | 4.3/– | over |
| G451 | norm_radius_squared | 16/– | 0/– | 256/– | 0/– | 0/– | 5.4/– | met |
| G311 | carrier | 0/– | 0/– | 256/– | 0/– | 0/– | 5.4/– | met |
| G312 | carrier_co | 81/– | 0/– | 640/– | 1/– | 2/– | 23.0/– | over |
| G313 | center | 162/– | 0/– | 896/– | 2/– | 4/– | 51.5/– | over |
| G314 | container | 81/– | 0/– | 896/– | 2/– | 3/– | 43.2/– | over |
| G315 | partner | 178/– | 0/– | 6272/– | 6/– | 61/– | 92.4/– | over |
| G378 | wedge_round_point_round_point | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 20.0/2.8 | over |
| G379 | wedge_dipole_round_point | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 19.9/3.4 | over |
| G380 | wedge_round_point_dipole | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 20.0/3.6 | over |
| G381 | wedge_circle_round_point | 81/4 | 0/0 | 384/72 | 0/0 | 0/0 | 20.0/2.0 | over |
| G382 | wedge_round_point_circle | 81/4 | 0/0 | 384/72 | 0/0 | 0/0 | 20.0/1.9 | over |
| G383 | wedge_dipole_dipole | 81/6 | 0/0 | 384/104 | 0/0 | 0/0 | 19.9/2.5 | over |
| G384 | wedge_anti_circle_circle | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 18.4/2.9 | over |
| G385 | wedge_anti_circle_dipole | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 18.5/3.8 | over |
| G386 | wedge_anti_dipole_circle | 81/12 | 0/0 | 384/112 | 0/0 | 0/0 | 18.3/3.8 | over |
| G387 | wedge_anti_dipole_dipole | 81/6 | 0/0 | 384/104 | 0/0 | 0/0 | 18.3/2.5 | over |
| G388 | wedge_anti_circle_round_point | 81/4 | 0/0 | 384/72 | 0/0 | 0/0 | 18.3/2.0 | over |
| G389 | wedge_anti_round_point_circle | 81/4 | 0/0 | 384/72 | 0/0 | 0/0 | 18.3/1.9 | over |
| G390 | dot_round_point_round_point | 16/4 | 0/0 | 384/72 | 0/0 | 0/0 | 7.2/1.7 | over |
| G391 | dot_dipole_dipole | 16/6 | 0/0 | 384/104 | 0/0 | 0/0 | 7.2/2.4 | over |
| G392 | dot_circle_circle | 16/4 | 0/0 | 384/72 | 0/0 | 0/0 | 7.2/1.7 | over |
| G393 | dot_anti_round_point_round_point | 16/4 | 0/0 | 384/72 | 0/0 | 0/0 | 6.8/1.7 | over |
| G394 | dot_anti_dipole_dipole | 16/6 | 0/0 | 384/104 | 0/0 | 0/0 | 6.8/2.3 | over |
| G395 | dot_anti_circle_circle | 16/4 | 0/0 | 384/72 | 0/0 | 0/0 | 6.8/1.7 | over |
| G396 | complement_right_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.7/1.0 | over |
| G397 | complement_left_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.1/1.0 | over |
| G398 | reverse_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.2/0.8 | over |
| G399 | reverse_anti_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.5/0.8 | over |
| G400 | dual_bulk_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.8/1.0 | over |
| G401 | dual_weight_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.8/1.0 | over |
| G402 | bulk_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 7.0/0.8 | over |
| G403 | weight_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 4.2/0.9 | over |
| G404 | bulk_flat_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.4/0.9 | over |
| G405 | weight_flat_round_point | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.2/0.4 | over |
| G492 | norm_bulk_round_point | 4/2 | 0/0 | 304/40 | 1/0 | 1/0 | 2.0/2.0 | over |
| G493 | norm_weight_round_point | 4/0 | 0/0 | 304/40 | 1/0 | 1/0 | 2.0/0.4 | over |
| G494 | norm_bulk_flat_round_point | 4/0 | 0/0 | 304/40 | 1/0 | 1/0 | 2.0/0.4 | over |
| G495 | norm_weight_flat_round_point | 4/0 | 0/0 | 304/40 | 1/0 | 1/0 | 1.5/0.4 | over |
| G496 | norm_radius_round_point | 16/4 | 0/0 | 304/48 | 1/0 | 1/0 | 4.3/2.0 | over |
| G497 | norm_bulk_squared_round_point | 4/2 | 0/0 | 256/40 | 0/0 | 0/0 | 6.9/0.7 | over |
| G498 | norm_weight_squared_round_point | 4/1 | 0/0 | 256/40 | 0/0 | 0/0 | 5.0/0.7 | over |
| G499 | norm_bulk_flat_squared_round_point | 4/1 | 0/0 | 256/40 | 0/0 | 0/0 | 7.0/0.4 | over |
| G500 | norm_weight_flat_squared_round_point | 4/0 | 0/0 | 256/40 | 0/0 | 0/0 | 5.0/0.7 | over |
| G501 | norm_radius_squared_round_point | 16/4 | 0/0 | 256/40 | 0/0 | 0/0 | 5.4/0.8 | over |
| G406 | attitude_round_point | 0/0 | 0/0 | 256/40 | 0/0 | 0/0 | 6.5/0.4 | over |
| G407 | carrier_round_point | 0/0 | 0/0 | 256/56 | 0/0 | 0/0 | 5.2/0.8 | over |
| G408 | carrier_co_round_point | 81/0 | 0/0 | 640/40 | 1/0 | 2/0 | 23.0/0.4 | over |
| G409 | center_round_point | 162/4 | 0/0 | 896/64 | 2/0 | 4/0 | 51.5/0.9 | over |
| G410 | container_round_point | 81/6 | 0/0 | 896/64 | 2/0 | 3/0 | 43.0/1.4 | over |
| G411 | partner_round_point | 178/8 | 0/0 | 6272/64 | 6/0 | 61/0 | 92.5/1.6 | over |
| G412 | complement_right_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.7/1.5 | over |
| G413 | complement_left_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.3/1.5 | over |
| G414 | reverse_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.4/2.0 | over |
| G415 | reverse_anti_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.5/2.0 | over |
| G416 | dual_bulk_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.8/2.3 | over |
| G417 | dual_weight_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 3.8/2.0 | over |
| G418 | bulk_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 7.1/2.6 | over |
| G419 | weight_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 4.2/2.4 | over |
| G420 | bulk_flat_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.5/2.6 | over |
| G421 | weight_flat_dipole | 0/0 | 0/0 | 256/96 | 0/0 | 0/0 | 6.3/2.5 | over |
| G502 | norm_bulk_dipole | 4/0 | 0/0 | 304/56 | 1/0 | 1/0 | 2.1/0.5 | over |
| G503 | norm_weight_dipole | 4/2 | 0/0 | 304/56 | 1/0 | 1/0 | 2.1/2.1 | over |
| G504 | norm_bulk_flat_dipole | 4/2 | 0/0 | 304/56 | 1/0 | 1/0 | 2.1/2.1 | over |
| G505 | norm_weight_flat_dipole | 4/0 | 0/0 | 304/56 | 1/0 | 1/0 | 2.1/0.7 | over |
| G506 | norm_radius_dipole | 16/5 | 0/0 | 304/64 | 1/0 | 1/0 | 4.3/2.1 | over |
| G507 | norm_bulk_squared_dipole | 4/1 | 0/0 | 256/56 | 0/0 | 0/0 | 6.9/0.7 | over |
| G508 | norm_weight_squared_dipole | 4/2 | 0/0 | 256/56 | 0/0 | 0/0 | 5.1/0.8 | over |
| G509 | norm_bulk_flat_squared_dipole | 4/2 | 0/0 | 256/56 | 0/0 | 0/0 | 6.9/0.8 | over |
| G510 | norm_weight_flat_squared_dipole | 4/1 | 0/0 | 256/56 | 0/0 | 0/0 | 5.1/0.5 | over |
| G511 | norm_radius_squared_dipole | 16/5 | 0/0 | 256/56 | 0/0 | 0/0 | 5.4/1.5 | over |
| G422 | attitude_dipole | 0/0 | 0/0 | 256/80 | 0/0 | 0/0 | 6.4/1.0 | over |
| G423 | carrier_dipole | 0/0 | 0/0 | 256/72 | 0/0 | 0/0 | 5.2/1.4 | over |
| G424 | carrier_co_dipole | 81/0 | 0/0 | 640/72 | 1/0 | 2/0 | 23.0/1.4 | over |
| G425 | center_dipole | 162/9 | 0/0 | 896/80 | 2/0 | 4/0 | 51.3/2.5 | over |
| G426 | container_dipole | 81/9 | 0/0 | 896/80 | 2/0 | 3/0 | 42.9/2.0 | over |
| G427 | partner_dipole | 178/15 | 0/0 | 6272/96 | 6/0 | 61/0 | 94.9/2.8 | over |
| G428 | complement_right_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.7/1.0 | over |
| G429 | complement_left_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.2/1.0 | over |
| G430 | reverse_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.4/0.8 | over |
| G431 | reverse_anti_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.5/0.8 | over |
| G432 | dual_bulk_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.8/0.8 | over |
| G433 | dual_weight_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 3.8/0.8 | over |
| G434 | bulk_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 7.1/0.4 | over |
| G435 | weight_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 4.2/1.1 | over |
| G436 | bulk_flat_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.6/0.9 | over |
| G437 | weight_flat_circle | 0/0 | 0/0 | 256/64 | 0/0 | 0/0 | 6.3/1.1 | over |
| G512 | norm_bulk_circle | 4/0 | 0/0 | 304/40 | 1/0 | 1/0 | 1.6/0.4 | over |
| G513 | norm_weight_circle | 4/0 | 0/0 | 304/40 | 1/0 | 1/0 | 2.1/0.7 | over |
| G514 | norm_bulk_flat_circle | 4/0 | 0/0 | 304/40 | 1/0 | 1/0 | 2.1/0.4 | over |
| G515 | norm_weight_flat_circle | 4/2 | 0/0 | 304/40 | 1/0 | 1/0 | 2.1/2.1 | over |
| G516 | norm_radius_circle | 16/4 | 0/0 | 304/48 | 1/0 | 1/0 | 4.3/2.1 | over |
| G517 | norm_bulk_squared_circle | 4/0 | 0/0 | 256/40 | 0/0 | 0/0 | 6.9/0.4 | over |
| G518 | norm_weight_squared_circle | 4/1 | 0/0 | 256/40 | 0/0 | 0/0 | 5.1/0.7 | over |
| G519 | norm_bulk_flat_squared_circle | 4/1 | 0/0 | 256/40 | 0/0 | 0/0 | 6.9/0.4 | over |
| G520 | norm_weight_flat_squared_circle | 4/2 | 0/0 | 256/40 | 0/0 | 0/0 | 5.1/0.7 | over |
| G521 | norm_radius_squared_circle | 16/4 | 0/0 | 256/40 | 0/0 | 0/0 | 5.4/0.8 | over |
| G438 | attitude_circle | 0/0 | 0/0 | 256/80 | 0/0 | 0/0 | 6.4/2.4 | over |
| G439 | carrier_circle | 0/0 | 0/0 | 256/40 | 0/0 | 0/0 | 5.2/0.4 | over |
| G440 | carrier_co_circle | 81/0 | 0/0 | 640/56 | 1/0 | 2/0 | 23.0/0.8 | over |
| G441 | center_circle | 162/6 | 0/0 | 896/64 | 2/0 | 4/0 | 51.2/1.5 | over |
| G442 | container_circle | 81/4 | 0/0 | 896/64 | 2/0 | 3/0 | 42.9/1.4 | over |
| G443 | partner_circle | 178/8 | 0/0 | 6272/64 | 6/0 | 61/0 | 96.9/1.6 | over |
| G558 | bulk_point_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 7.2/0.7 | over |
| G559 | weight_point_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 4.2/0.5 | over |
| G560 | bulk_flat_point_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 6.6/0.8 | over |
| G561 | weight_flat_point_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 6.3/0.7 | over |
| G562 | norm_bulk_point_flat | 4/0 | 0/0 | 304/32 | 1/0 | 1/0 | 1.6/0.4 | over |
| G563 | norm_weight_point_flat | 4/0 | 0/0 | 304/32 | 1/0 | 1/0 | 1.6/0.4 | over |
| G564 | norm_bulk_flat_point_flat | 4/2 | 0/0 | 304/32 | 1/0 | 1/0 | 2.1/2.1 | over |
| G565 | norm_weight_flat_point_flat | 4/0 | 0/0 | 304/32 | 1/0 | 1/0 | 2.1/0.4 | over |
| G566 | norm_bulk_squared_point_flat | 4/0 | 0/0 | 256/32 | 0/0 | 0/0 | 7.0/0.4 | over |
| G567 | norm_weight_squared_point_flat | 4/0 | 0/0 | 256/32 | 0/0 | 0/0 | 5.1/0.4 | over |
| G568 | norm_bulk_flat_squared_point_flat | 4/2 | 0/0 | 256/32 | 0/0 | 0/0 | 7.0/0.7 | over |
| G569 | norm_weight_flat_squared_point_flat | 4/1 | 0/0 | 256/32 | 0/0 | 0/0 | 5.1/0.7 | over |
| G570 | bulk_line_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 7.1/0.5 | over |
| G571 | weight_line_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 4.2/0.5 | over |
| G572 | bulk_flat_line_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 6.6/0.7 | over |
| G573 | weight_flat_line_flat | 0/0 | 0/0 | 256/48 | 0/0 | 0/0 | 6.3/0.8 | over |
| G574 | norm_bulk_line_flat | 4/0 | 0/0 | 304/32 | 1/0 | 1/0 | 1.6/0.4 | over |
| G575 | norm_weight_line_flat | 4/0 | 0/0 | 304/32 | 1/0 | 1/0 | 1.6/0.7 | over |
| G576 | norm_bulk_flat_line_flat | 4/0 | 0/0 | 304/32 | 1/0 | 1/0 | 2.1/0.4 | over |
| G577 | norm_weight_flat_line_flat | 4/2 | 0/0 | 304/32 | 1/0 | 1/0 | 2.1/2.1 | over |
| G578 | norm_bulk_squared_line_flat | 4/0 | 0/0 | 256/32 | 0/0 | 0/0 | 7.0/0.4 | over |
| G579 | norm_weight_squared_line_flat | 4/0 | 0/0 | 256/32 | 0/0 | 0/0 | 5.1/0.7 | over |
| G580 | norm_bulk_flat_squared_line_flat | 4/1 | 0/0 | 256/32 | 0/0 | 0/0 | 6.9/0.4 | over |
| G581 | norm_weight_flat_squared_line_flat | 4/2 | 0/0 | 256/32 | 0/0 | 0/0 | 5.1/0.7 | over |

### Multivector lower bound

| Op | Shape | Mul | Div | Roots | Bytes | Library mul/bytes |
|----|-------|-----|-----|-------|-------|-------------------|
| `∧` | Wedge | 81 | 0 | 0 | 384 | 81/384 |
| `∨` | Wedge | 81 | 0 | 0 | 384 | 81/384 |
| `⟑` | Geometric | 256 | 0 | 0 | 384 | 256/384 |
| `⟇` | Geometric | 256 | 0 | 0 | 384 | 256/384 |
| `∙` | FormScalar | 16 | 0 | 0 | 264 | 16/384 |
| `∘` | FormScalar | 16 | 0 | 0 | 264 | 16/384 |
| `∨★` | ContractBulk | 81 | 0 | 0 | 384 | 81/384 |
| `∨☆` | ContractWeight | 81 | 0 | 0 | 384 | 81/384 |
| `∧★` | ExpandBulk | 81 | 0 | 0 | 384 | 81/384 |
| `∧☆` | ExpandWeight | 81 | 0 | 0 | 384 | 81/384 |
| `+` | Componentwise | 0 | 0 | 0 | 384 | 0/512 |
| `-` | Componentwise | 0 | 0 | 0 | 384 | 0/384 |
| `projectCentral` | ExpandBulk + Wedge | 162 | 0 | 0 | 384 | 162/768 |
| `projectCentralAnti` | ContractBulk + Wedge | 162 | 0 | 0 | 384 | 162/768 |
| `projectOrthogonal` | ExpandWeight + Wedge | 162 | 0 | 0 | 384 | 162/768 |
| `projectOrthogonalAnti` | ContractWeight + Wedge | 162 | 0 | 0 | 384 | 162/768 |
| `∧` | Scale | 16 | 0 | 0 | 264 | 16/264 |
| `∙` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `∘` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `/` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `\` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `~` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `~∘` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `★` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `☆` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `-` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `|∙` | NormPart | 4 | 0 | 1 | 136 | 4/304 |
| `|∘` | NormPart | 4 | 0 | 1 | 136 | 4/304 |
| `|∙²` | NormPartSquared | 4 | 0 | 0 | 136 | 4/256 |
| `|∘²` | NormPartSquared | 4 | 0 | 0 | 136 | 4/256 |
| `|` | 2 NormPart | 8 | 0 | 2 | 136 | 8/480 |
| `^∙` | Unitize | 20 | 1 | 1 | 256 | 20/512 |
| `^∘` | Unitize | 20 | 1 | 1 | 256 | 20/512 |
| `^` | Unitize | 20 | 1 | 1 | 256 | 20/512 |
| `⊖` | ProductConstant | 0 | 0 | 0 | 256 | 0/256 |
| `{}` | Permutation | 0 | 0 | 0 | 256 | 0/392 |
| `{}` | Permutation | 0 | 0 | 0 | 256 | 0/392 |
| `■` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `□` | Permutation | 0 | 0 | 0 | 256 | 0/256 |
| `|■` | NormPart | 4 | 0 | 1 | 136 | 4/304 |
| `|□` | NormPart | 4 | 0 | 1 | 136 | 4/304 |
| `|■²` | NormPartSquared | 4 | 0 | 0 | 136 | 4/256 |
| `|□²` | NormPartSquared | 4 | 0 | 0 | 136 | 4/256 |
| `|⊘` | Norm | 16 | 0 | 1 | 136 | 16/304 |
| `|⊘²` | NormSquared | 16 | 0 | 0 | 136 | 16/256 |
| `⊟` | ProductConstant | 0 | 0 | 0 | 256 | 0/256 |
| `⊞` | ProductConstant | 0 | 0 | 0 | 256 | 81/640 |
| `⊙` | Center | 54 | 0 | 0 | 256 | 162/896 |
| `⊡` | Container | 54 | 0 | 0 | 256 | 81/896 |
| `⊛` | Permutation + Container + JoinCarrier | 108 | 0 | 0 | 256 | 178/6272 |
