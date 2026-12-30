module Backend.Structured.Assembly

-- Shared conventions of the two assemblers. These names and directives
-- do not belong to the program representation.
import Backend.Structured
import Data.String

%default total

-- Preserve established labels for ordinary names. A helper named entry
-- must not share branch labels with the entry point. Digits in a name
-- can also look like the statement numbers in nested paths.
export
procedure_path : String -> String
procedure_path name =
  if name == "entry" || isPrefixOf "proc" name || isPrefixOf "lookup" name ||
     any isDigit (unpack name)
    then ".Lbody." ++ name ++ "."
    else ".L" ++ name

-- Tables called x and x_length need distinct data and length symbols.
export
lookup_label : String -> String
lookup_label name =
  if isSuffixOf "_length" name
    then ".Ltable." ++ name ++ ".data"
    else ".Llookup_" ++ name

export
constant_length : (String, List Integer) -> String
constant_length (name, values) =
  ".equ " ++ lookup_label name ++ "_length, " ++ show (length values)

export
constant_words : (String, List Integer) -> List String
constant_words (name, values) =
  (lookup_label name ++ ":") :: map (\v => "    .word " ++ show v) values

export
checked_assembly : (Program -> String) -> Program -> String
checked_assembly emit program =
  case validate program of
    Left reason => ".error \"" ++ reason ++ "\""
    Right () => emit program
