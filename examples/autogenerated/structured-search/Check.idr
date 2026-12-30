module Check

import Backend.ARMThumb.Structured
import Contract
import System

main : IO ()
main = do
  arguments <- getArgs
  case arguments of
    [_, "words"] => putStr (emit_structured word_program)
    [_] => check_contract emit_structured
    _ => die "expected no arguments or words"
