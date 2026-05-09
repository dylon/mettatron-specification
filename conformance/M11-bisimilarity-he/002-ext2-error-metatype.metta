; Ext-2: get-metatype of (Error f msg) should return Error per MeTTaTron_specific.md.
; Per regression file mettatron_extensions_regression.rs:40-42, the syntactic
; test is DEFERRED. Empirical: MeTTaTron currently returns [Expression] (HE behavior).
; Ledger: MTT-HE-002.
!(get-metatype (Error foo "bad"))
