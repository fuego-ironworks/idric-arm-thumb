module Cavlc

import Shared
import Data.String

-- ITU-T H.264 (11/2007), §9.2, Table 9-5. Each row fixes TotalCoeff,
-- with codewords in TrailingOnes order. The nC >= 8 case needs six
-- bits and a single remapping, so it has no table.
tokens_low : List String
tokens_low =
  [ "1"
  , "000101 01"
  , "00000111 000100 001"
  , "000000111 00000110 0000101 00011"
  , "0000000111 000000110 00000101 000011"
  , "00000000111 0000000110 000000101 0000100"
  , "0000000001111 00000000110 0000000101 00000100"
  , "0000000001011 0000000001110 00000000101 000000100"
  , "0000000001000 0000000001010 0000000001101 0000000100"
  , "00000000001111 00000000001110 0000000001001 00000000100"
  , "00000000001011 00000000001010 00000000001101 0000000001100"
  , "000000000001111 000000000001110 00000000001001 00000000001100"
  , "000000000001011 000000000001010 000000000001101 00000000001000"
  , "0000000000001111 000000000000001 000000000001001 000000000001100"
  , "0000000000001011 0000000000001110 0000000000001101 000000000001000"
  , "0000000000000111 0000000000001010 0000000000001001 0000000000001100"
  , "0000000000000100 0000000000000110 0000000000000101 0000000000001000"
  ]

tokens_middle : List String
tokens_middle =
  [ "11"
  , "001011 10"
  , "000111 00111 011"
  , "0000111 001010 001001 0101"
  , "00000111 000110 000101 0100"
  , "00000100 0000110 0000101 00110"
  , "000000111 00000110 00000101 001000"
  , "00000001111 000000110 000000101 000100"
  , "00000001011 00000001110 00000001101 0000100"
  , "000000001111 00000001010 00000001001 000000100"
  , "000000001011 000000001110 000000001101 00000001100"
  , "000000001000 000000001010 000000001001 00000001000"
  , "0000000001111 0000000001110 0000000001101 000000001100"
  , "0000000001011 0000000001010 0000000001001 0000000001100"
  , "0000000000111 00000000001011 0000000000110 0000000001000"
  , "00000000001001 00000000001000 00000000001010 0000000000001"
  , "00000000000111 00000000000110 00000000000101 00000000000100"
  ]

tokens_high : List String
tokens_high =
  [ "1111"
  , "001111 1110"
  , "001011 01111 1101"
  , "001000 01100 01110 1100"
  , "0001111 01010 01011 1011"
  , "0001011 01000 01001 1010"
  , "0001001 001110 001101 1001"
  , "0001000 001010 001001 1000"
  , "00001111 0001110 0001101 01101"
  , "00001011 00001110 0001010 001100"
  , "000001111 00001010 00001101 0001100"
  , "000001011 000001110 00001001 00001100"
  , "000001000 000001010 000001101 00001000"
  , "0000001101 000000111 000001001 000001100"
  , "0000001001 0000001100 0000001011 0000001010"
  , "0000000101 0000001000 0000000111 0000000110"
  , "0000000001 0000000100 0000000011 0000000010"
  ]

tokens_chroma : List String
tokens_chroma =
  [ "01", "000111 1", "000100 000110 001"
  , "000011 0000011 0000010 000101"
  , "000010 00000011 00000010 0000000" ]

-- Tables 9-7, 9-8, 9-9(a) and 9-10. Rows for TotalCoeff 1..15, then
-- chroma DC 1..3, then run_before by zerosLeft 1..6 and 7 or more.
zero_and_run_codes : List String
zero_and_run_codes =
  [ "1 011 010 0011 0010 00011 00010 000011 000010 0000011 0000010 00000011 00000010 000000011 000000010 000000001"
  , "111 110 101 100 011 0101 0100 0011 0010 00011 00010 000011 000010 000001 000000"
  , "0101 111 110 101 0100 0011 100 011 0010 00011 00010 000001 00001 000000"
  , "00011 111 0101 0100 110 101 100 0011 011 0010 00010 00001 00000"
  , "0101 0100 0011 111 110 101 100 011 0010 00001 0001 00000"
  , "000001 00001 111 110 101 100 011 010 0001 001 000000"
  , "000001 00001 101 100 011 11 010 0001 001 000000"
  , "000001 0001 00001 011 11 10 010 001 000000"
  , "000001 000000 0001 11 10 001 01 00001"
  , "00001 00000 001 11 10 01 0001"
  , "0000 0001 001 010 1 011"
  , "0000 0001 01 1 001"
  , "000 001 1 01"
  , "00 01 1"
  , "0 1"
  , "1 01 001 000", "1 01 00", "1 0"
  , "1 0", "1 01 00", "11 10 01 00", "11 10 01 001 000"
  , "11 10 011 010 001 000", "11 000 001 011 010 101 100"
  , "111 110 101 100 011 010 001 0001 00001 000001 0000001 00000001 000000001 0000000001 00000000001" ]

-- Build prefix trees once when generating the assembly. Each pair of
-- consecutive words denotes the destinations of the next 0 and 1 bits.
-- Leaves are symbols 0..67 or 127 for an unused prefix. A branch stores
-- its pair's word offset plus 128. The decoder never reads past a code.
Codebook : Type
Codebook = List (List Char, Integer)

row_codes : Integer -> String -> Codebook
row_codes start line = zip (map unpack (words line)) [start .. start + 15]

token_codes : List String -> Codebook
token_codes rows = concat (zipWith row_codes (map (*4) [0..16]) rows)

descend : Char -> Codebook -> Codebook
descend direction [] = []
descend direction (([], symbol) :: rest) = descend direction rest
descend direction (((b :: bs), symbol) :: rest) =
  if b == direction then (bs, symbol) :: descend direction rest else descend direction rest

tree : Nat -> Integer -> Codebook -> (Integer, List Integer)
tree _ base [] = (127, [])
tree _ base [([], symbol)] = (symbol, [])
tree Z base entries = (127, [])
tree (S depth) base entries =
  let (l, ls) = tree depth (base + 2) (descend '0' entries)
      (r, rs) = tree depth (base + 2 + cast (length ls)) (descend '1' entries)
   in (base + 128, l :: r :: (ls ++ rs))

forest : Integer -> List Codebook -> (List Integer, List Integer)
forest base [] = ([], [])
forest base (entries :: rest) =
  let (root, edges) = tree 16 base entries
      (roots, more) = forest (base + cast (length edges)) rest
   in (root :: roots, edges ++ more)

public export
cavlc_tables : List (String, List Integer)
cavlc_tables =
  let tokens = map token_codes [tokens_low, tokens_middle, tokens_high, tokens_chroma]
      (roots, edges) = forest 0 (tokens ++ map (row_codes 0) zero_and_run_codes)
   in [ ("cavlc_roots", roots), ("cavlc_edges", edges)
      , ("cavlc_scan", [0,1,4,8,5,2,3,6,9,12,13,10,7,11,14,15]) ]

-- Table 0 is the caller's raster block. Table 1 stores levels read in
-- reverse scan order until total_zeros and run_before are available.
symbol, trailing, index_in_block, suffix_length, suffix_bits : Value
symbol = Local 8
trailing = Local 9
index_in_block = Local 10
suffix_length = Local 11
suffix_bits = Local 12

magnitude, level_code, zeros_left, scan_position, raster_index : Value
magnitude = Local 13
level_code = Local 14
zeros_left = Local 15
scan_position = Local 16
raster_index = Local 17

decode_symbol : List Step
decode_symbol =
  [ SetLocal symbol (Lookup "cavlc_roots" symbol)
  , While (above symbol 127)
      [ Call "read_bit"
      , SetLocal symbol (Lookup "cavlc_edges" (symbol - 128 + next_bit)) ]
  , Require (below symbol 127) ]

decode_token : List Step
decode_token =
  [ Decide (above context_count 7)
      (read_bits 6 ++ [Decide (same code 3) [SetLocal symbol 0] [SetLocal symbol (code + 4)]])
      [ Decide (below context_count 0) [SetLocal symbol 3]
          [ SetLocal symbol (above context_count 1 + above context_count 3) ]
      , Call "decode_symbol" ]
  , SetLocal total_coeff (right_by symbol 2)
  , SetLocal trailing (both symbol 3)
  , Require (Combine AtMost total_coeff maximum)
  , Require (Combine AtMost trailing total_coeff) ]

-- §9.2.2. Baseline limits level_prefix to 15 (A.2.1). Prefix 14
-- at suffix length zero takes four extra bits. Prefix 15 always takes
-- twelve, with a further bias of 15 when suffix length is zero.
read_level : List Step
read_level =
  [ Call "unary", Require (below zeros 16)
  , SetLocal suffix_bits suffix_length
  , SetLocal level_code (left_by zeros suffix_length)
  , Decide (same zeros 15)
      [ SetLocal suffix_bits 12
      , Decide (same suffix_length 0) [SetLocal level_code 30] [] ]
      [ Decide (both (same zeros 14) (same suffix_length 0)) [SetLocal suffix_bits 4] [] ]
  ] ++ read_bits suffix_bits ++
  [ SetLocal level_code (level_code + code)
  , Decide (both (same index_in_block trailing) (below trailing 3))
      [SetLocal level_code (level_code + 2)] []
  , SetLocal magnitude (right_by (level_code + 2) 1)
  , SetWord 1 index_in_block (magnitude * (1 - (both level_code 1 * 2)))
  , Decide (same suffix_length 0) [SetLocal suffix_length 1] []
  , Decide (both (below suffix_length 6) (above magnitude (left_by 3 (suffix_length - 1))))
      [advance suffix_length] [] ]

decode_levels : List Step
decode_levels =
  [ SetLocal index_in_block 0
  , While (below index_in_block trailing)
      [ Call "read_bit", SetWord 1 index_in_block (1 - next_bit * 2), advance index_in_block ]
  , SetLocal suffix_length (both (above total_coeff 10) (below trailing 3))
  , While (below index_in_block total_coeff)
      [ Call "read_level", advance index_in_block ] ]

-- Start at the highest occupied scan position. The last run is implicit.
-- AC-only blocks skip the DC position. A chroma DC block uses raster order.
place_levels : List Step
place_levels =
  [ SetLocal zeros_left 0
  , Decide (below total_coeff maximum)
      [ SetLocal symbol (total_coeff + 3 + same maximum 4 * 15)
      , Call "decode_symbol"
      , SetLocal zeros_left symbol
      , Require (Combine AtMost (zeros_left + total_coeff) maximum) ] []
  , SetLocal scan_position (zeros_left + total_coeff - 1 + same maximum 15)
  , SetLocal index_in_block 0
  , While (below index_in_block total_coeff)
      [ Decide (same maximum 4)
          [SetLocal raster_index scan_position]
          [SetLocal raster_index (Lookup "cavlc_scan" scan_position)]
      , SetWord 0 raster_index (WordAt 1 index_in_block)
      , advance index_in_block
      , Decide (both (above zeros_left 0) (below index_in_block total_coeff))
          [ Decide (above zeros_left 6) [SetLocal symbol 28] [SetLocal symbol (21 + zeros_left)]
          , Call "decode_symbol", Require (Combine AtMost symbol zeros_left)
          , SetLocal zeros_left (zeros_left - symbol)
          , SetLocal scan_position (scan_position - symbol) ] []
      , SetLocal scan_position (scan_position - 1) ] ]

cavlc : List Step
cavlc =
  [ SetLocal index_in_block 0
  , While (below index_in_block 16)
      [ SetWord 0 index_in_block 0, advance index_in_block ]
  , Call "decode_token"
  , Decide total_coeff [Call "decode_levels", Call "place_levels"] [] ]

public export
cavlc_helpers : List (String, List Step)
cavlc_helpers =
  [ ("cavlc", cavlc), ("decode_symbol", decode_symbol), ("decode_token", decode_token)
  , ("decode_levels", decode_levels), ("read_level", read_level), ("place_levels", place_levels) ]
