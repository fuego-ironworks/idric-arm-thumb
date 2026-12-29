module Shared

import public Backend.ARMThumb.Structured

public export
same, different, below, above, both, either_bit, left_by, right_by, signed_right : Value -> Value -> Value
same = Combine Same
different = Combine Different
below = Combine Below
above = Combine Above
both = Combine Both
either_bit = Combine EitherBits
left_by = Combine Shift
right_by = Combine UnsignedRight
signed_right = Combine SignedRight

public export
advance : Value -> Step
advance field = SetLocal field (field + 1)

public export
position, next_bit, remaining, code, zeros, context_count, maximum, total_coeff : Value
position = Local 0
next_bit = Local 1
remaining = Local 2
code = Local 3
zeros = Local 4
context_count = Local 5
maximum = Local 6
total_coeff = Local 7

-- 8..31 for CAVLC, 32..71 for prediction and transforms.
public export
column, row, plane_id, mode, tile_x, tile_y : Value
column = Local 72
row = Local 73
plane_id = Local 74
mode = Local 75
tile_x = Local 76
tile_y = Local 77

public export
read_bit : List Step
read_bit =
  [ Require (below position (InputSize * 8))
  , SetLocal next_bit (both (right_by (ByteAt InputBytes (right_by position 3)) (7 - both position 7)) 1)
  , advance position ]

public export
collect : List Step
collect =
  [ While (above remaining 0)
      [ Call "read_bit"
      , SetLocal code (code * 2 + next_bit)
      , SetLocal remaining (remaining - 1) ] ]

public export
read_bits : Value -> List Step
read_bits count = [SetLocal code 0, SetLocal remaining count, Call "collect"]

public export
unary : List Step
unary =
  [ SetLocal zeros 0, Call "read_bit"
  , While (same next_bit 0)
      [ advance zeros, Require (below zeros 32), Call "read_bit" ] ]

public export
unsigned_code : List Step
unsigned_code =
  [ Call "unary", Require (below zeros 17), SetLocal code 1, SetLocal remaining zeros
  , Call "collect", SetLocal code (code - 1) ]

public export
signed_code : List Step
signed_code =
  [ Call "unsigned_code"
  , Decide (both code 1)
      [SetLocal code (right_by (code + 1) 1)]
      [SetLocal code (0 - right_by code 1)] ]

public export
expect : Value -> List Step
expect expected = [Call "unsigned_code", Require (same code expected)]

public export
align_zero : List Step
align_zero =
  [ While (both position 7) [Call "read_bit", Require (same next_bit 0)] ]
