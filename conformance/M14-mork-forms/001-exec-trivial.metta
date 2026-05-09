; M14: MORK exec form
; Note: empirical testing reveals exec does NOT add the consequent to the
; space at v1.0; the firing/insertion semantics are documented in §23 as
; implementation-status incomplete. This fixture pins the observable
; behavior: add-atom and get-atoms work; exec returns [] without firing.
!(add-atom &self (parent alice bob))
!(exec 0 (, (parent $p $c)) (, (child $c $p)))
!(get-atoms &self)
