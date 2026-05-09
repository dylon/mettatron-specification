; Ext-6: Cartesian product over non-deterministic args.
; Trigger requires rule-defined nondeterminism (NOT literal superpose):
; the literal `(superpose (1 2))` form is intercepted at a higher level and
; does not feed Cartesian unfolding into `+`.
; Empirically verified: (+ (xs) 10) where (xs) yields {1,2} produces {11,12}.
; Ledger: MTT-HE-006.
(= (xs) 1)
(= (xs) 2)
!(+ (xs) 10)
