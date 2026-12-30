module Search

import Backend.Structured

delimiter, cursor, candidate, searching : Value
delimiter = Local 0
cursor = Local 1
candidate = Local 2
searching = Local 3

-- The selector occupies byte zero. A cursor in 1..256 has a byte-sized
-- payload offset. Reading the next byte is legal only on a mismatch.
inspect_byte : List Step
inspect_byte =
  [ Decide (Combine Same candidate delimiter)
      [ SetByte 0 (cursor - 1), SetLocal searching 0 ]
      [ SetLocal cursor (cursor + 1)
      , Require (Combine AtMost cursor 256)
      , SetLocal candidate (ByteAt InputBytes cursor) ] ]

find_delimiter : List Step
find_delimiter =
  [ SetLocal delimiter (Lookup "delimiters" (ByteAt InputBytes 0))
  , SetLocal cursor 1
  , SetLocal candidate (ByteAt InputBytes cursor)
  , SetLocal searching 1
  , While searching [Call "inspect_byte"] ]

public export
search_program : Program
search_program =
  Kernel "find_delimiter" (Memory 1 4 0 0) find_delimiter
    [("inspect_byte", inspect_byte)] [("delimiters", [9, 10, 44])]
