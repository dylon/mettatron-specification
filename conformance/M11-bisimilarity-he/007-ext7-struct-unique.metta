; Ext-7: struct-unique-atom uses byte-identity dedup (PeTTa-compat);
; whereas unique-atom (HE-compat) uses alpha-equivalence dedup.
; Two pattern variables $x and $y are alpha-equivalent but byte-distinct,
; so unique-atom collapses them to one entry, struct-unique-atom keeps both.
; Ledger: MTT-HE-007.
!(struct-unique-atom (($x) ($y)))
