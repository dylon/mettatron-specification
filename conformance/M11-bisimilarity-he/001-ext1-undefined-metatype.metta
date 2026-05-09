; Ext-1: get-metatype of an inner-eval-yielding-zero-results.
; Per MeTTaTron_specific.md, this should return [Undefined].
; Per regression file mettatron_extensions_regression.rs:40-42, the
; syntactic test is DEFERRED — the empirical behavior with the spec's
; intended trigger is unclear. This fixture is XFAIL pending resolution.
; Ledger: MTT-HE-001.
!(get-metatype (empty))
