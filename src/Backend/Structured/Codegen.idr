module Backend.Structured.Codegen

import Backend.Structured
import Backend.Structured.Lower
import Compiler.Common
import Core.Context
import Core.Env
import Core.Normalise
import Core.TT
import Data.String
import Idris.Syntax
import Libraries.Utils.Path
import System

%default covering

fail_compile : String -> Core a
fail_compile reason = coreLift $ die ("structured: " ++ reason)

-- Check both sides of the external interface before using erased ANF.
-- The word arguments count excludes the initial, opaque input span.
word_signature : Nat -> Term variables -> Bool
word_signature 0 (PrimVal _ (PrT Bits32Type)) = True
word_signature (S count) (Bind _ _ (Pi _ quantity Explicit (PrimVal _ (PrT Bits32Type))) rest) =
  not (isErased quantity) && word_signature count rest
word_signature _ _ = False

signature : Nat -> Term variables -> Bool
signature count (Bind _ _ (Pi _ quantity Explicit (Ref _ (TyCon 0) name)) rest) =
  not (isErased quantity) && name == input_name "InputSpan" && word_signature count rest
signature _ _ = False

check_type : {auto c : Ref Ctxt Defs} -> Name -> Nat -> Core ()
check_type name count = do
  definitions <- get Ctxt
  Just source <- lookupTyExact name (gamma definitions)
    | _ => fail_compile ("missing type for " ++ show name)
  normal <- normalise definitions Env.empty source
  full <- toFullNames normal
  unless (signature count full) (fail_compile ("invalid signature for " ++ show name))

check_interface : {auto c : Ref Ctxt Defs} -> Name -> Core ()
check_interface name = do
  check_type name 0
  definitions <- get Ctxt
  Just (TCon 0 _ _ flags _ _ _) <- lookupDefExact (input_name "InputSpan") (gamma definitions)
    | _ => fail_compile "missing StructuredInput.InputSpan"
  unless flags.external (fail_compile "InputSpan must be external")
  Just (ExternDef 2) <- lookupDefExact (input_name "read_byte") (gamma definitions)
    | _ => fail_compile "expected external StructuredInput.read_byte"
  check_type (input_name "read_byte") 1

compile_structured : (Program -> String) ->
  Ref Ctxt Defs -> Ref Syn SyntaxInfo -> String -> String ->
  ClosedTerm -> String -> Core (Maybe String)
compile_structured emit definitions syntax temporary_directory output_directory term output = do
  compiled <- getCompileDataWith ["structured"] False Administrative_Normal_Form term
  [(internal, symbol)] <- pure (exported compiled)
    | _ => fail_compile "expected exactly one structured export"
  name <- toFullNames internal
  check_interface name
  case lower_function (anf compiled) name symbol of
    Left reason => fail_compile reason
    Right program => do
      let assembly = emit program
      when (isInfixOf ".error" assembly) (fail_compile ("emitter rejected " ++ symbol))
      let path = output_directory </> (output ++ ".structured.S")
      Core.writeFile path assembly
      pure (Just path)

execute_structured : Ref Ctxt Defs -> Ref Syn SyntaxInfo -> String -> ClosedTerm -> Core ()
execute_structured _ _ _ _ = fail_compile "assembly output only"

export
structured_codegen : (Program -> String) -> Codegen
structured_codegen emit = MkCG (compile_structured emit) execute_structured Nothing Nothing
