;; extends

; refactoring.nvim provides Go print generation but no enclosing function path.
([
  (function_declaration name: (identifier) @_name)
  (method_declaration name: (field_identifier) @_name)
] @debug_path_segment
  (#set! text @_name))

((func_literal) @debug_path_segment
  (#set! text "(anon)"))
