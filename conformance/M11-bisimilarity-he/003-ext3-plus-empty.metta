; Ext-3: arithmetic with (empty) sentinel annihilates the branch.
; Empirically verified: (+ (empty) 10) returns []. Note the trigger MUST
; use the call form `(empty)`, not the literal symbol `Empty`.
; Source-pinned by mettatron_extensions_regression.rs:48-59 (ext3_*).
; Ledger: MTT-HE-003.
!(+ (empty) 10)
