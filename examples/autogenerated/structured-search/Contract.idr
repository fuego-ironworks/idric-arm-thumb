module Contract

import Backend.Structured
import Data.List
import System

-- Barely different names must not alias the compiler's internal labels.
-- Each shift is an actual operation in the generated function.
export
word_program : Program
word_program =
  let sign_bit = Lookup "sign" 0
      width = Lookup "sign_length" 0
      check = \actual, expected => Require (Combine Same actual expected)
      values = map Local [0,1,2,3,4,5,6]
      load = \i => SetLocal (Local i) (Literal (1 + cast i))
   in Kernel "check_words" (Memory 1 8 0 0)
      ([Decide 1 [Call "entry"] [Require 0]] ++ map load [0,1,2,3,4,5,6,7] ++
       [ check (foldl (+) (Local 0) (map Local [1,2,3,4,5,6,7])) 36
       , check (foldr (+) (Local 7) values) 36
       , check (foldr (-) (Local 7) values) (0 - 4)
       -- The ninth operand exceeds even AArch64's eight registers.
       , check (0 - foldr (-) (Local 7) values) 4 ])
      [("entry",
        [ Decide 1 [check (Combine Shift 1 31) sign_bit] [Require 0]
        , check (Combine UnsignedRight sign_bit 31) 1
        , check (Combine UnsignedRight sign_bit width) 0
        , check (Combine SignedRight sign_bit width) (0 - 1)
        , check (Combine SignedRight sign_bit 255) (0 - 1)
        , check (Combine Shift 1 33) 0
        , check (Combine Shift 1 256) 1
        , check (Combine Shift 1 257) 2
        , check (Combine Below sign_bit 0) 1
        , check (sign_bit + sign_bit) 0 ])]
      [("sign", [2147483648]), ("sign_length", [32])]

-- These checks invoke the public emitter. A malformed program must
-- produce just the diagnostic and no partial function or assembler label.
cases : List (String, Program)
cases =
  let memory = Memory 1 2 4 1
      test = Kernel "probe" memory
   in [ ("unknown helper", test [Decide 0 [Call "missing"] []] [] [])
      , ("recursive helper", test [Call "a"] [("a", [Call "b"]), ("b", [While 1 [Call "a"]])] [])
      , ("invalid or duplicate name", test [] [("a", []), ("a", [])] [])
      , ("invalid or duplicate name", test [] [] [("t", [1]), ("t", [2])])
      , ("invalid or duplicate name", Kernel "two names" memory [] [] [])
      , ("invalid constant array", test [] [] [("empty", [])])
      , ("invalid constant array", test [] [] [("overflow", [4294967296])])
      , ("invalid byte assignment", test [SetByte 0 (Lookup "missing" 0)] [] [])
      , ("local destination required", test [SetLocal InputSize 1] [] [])
      , ("invalid local assignment", test [SetLocal (Local 2) 1] [] [])
      , ("invalid word assignment", test [SetWord 1 0 2] [] [])
      , ("invalid condition", test [While (WordAt 0 (Local 2)) []] [] [])
      , ("invalid workspace layout", Kernel "probe" (Memory 1 (-1) 0 0) [] [] [])
      , ("invalid workspace layout", Kernel "probe" (Memory 1 1 2147483648 2147483648) [] [] [])
      ]

export
check_contract : (Program -> String) -> IO ()
check_contract emit = do
  for_ cases $ \(reason, program) =>
    unless (emit program == ".error \"" ++ reason ++ "\"") $
      die ("unexpected acceptance or diagnostic for " ++ reason)
  putStrLn ("Rejected " ++ show (length cases) ++ " malformed structured programs.")
