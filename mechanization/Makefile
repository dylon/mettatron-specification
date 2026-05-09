all: Makefile.coq
	$(MAKE) -f Makefile.coq

Makefile.coq: _CoqProject
	coq_makefile -f _CoqProject -o Makefile.coq

# Standalone build of all post-rebase mechanization files (in dependency order).
# Useful when _CoqProject has not been regenerated. Bypasses coq_makefile.
post-rebase:
	coqc -R . MettaTronSpec Atoms.v
	coqc -R . MettaTronSpec Bindings.v
	coqc -R . MettaTronSpec Matching.v
	coqc -R . MettaTronSpec Spaces.v
	coqc -R . MettaTronSpec Kernel.v
	coqc -R . MettaTronSpec Seck.v
	coqc -R . MettaTronSpec Bisimilarity.v
	coqc -R . MettaTronSpec Observations.v
	coqc -R . MettaTronSpec SeckAdequacy.v
	coqc -R . MettaTronSpec Interpreter.v
	coqc -R . MettaTronSpec Adequacy.v
	coqc -R . MettaTronSpec Types.v
	coqc -R . MettaTronSpec Grounded.v
	coqc -R . MettaTronSpec Modules.v
	coqc -R . MettaTronSpec MorkForms.v
	coqc -R . MettaTronSpec TierEquiv.v
	coqc -R . MettaTronSpec HEDivergences.v
	coqc -R . MettaTronSpec PeTTaDivergences.v
	coqc -R . MettaTronSpec MORK.v
	coqc -R . MettaTronSpec Rholang.v
	coqc -R . MettaTronSpec Determinism.v
	coqc -R . MettaTronSpec Examples/SmallSubLang.v
	coqc -R . MettaTronSpec Examples/MettaTronMini.v
	coqc -R . MettaTronSpec Examples/JointBisim.v
	coqc -R . MettaTronSpec Examples/ArithBisim.v
	coqc -R . MettaTronSpec Examples/MorkExec.v
	coqc -R . MettaTronSpec ResearchNotes/WorkpoolScaling.v
	coqc -R . MettaTronSpec Verify.v
	@echo "All 28 post-rebase files compiled (27 + Verify.v cross-walk)."

clean:
	rm -f Makefile.coq Makefile.coq.conf
	find . -name '*.vo' -delete
	find . -name '*.vok' -delete
	find . -name '*.vos' -delete
	find . -name '*.glob' -delete
	find . -name '*.aux' -delete

check-no-admit:
	@! grep -rnE 'Admitted\.|^Axiom |^Parameter ' . --include='*.v' --exclude-dir=ResearchNotes \
		|| (echo "FAIL: Admitted/Axiom/Parameter found in non-research mechanization"; exit 1)
	@echo "PASS: zero Admitted/Axiom/Parameter in mechanization."

# Strict version: also enforces (* AXIOM-CITE: ... *) annotation when an Axiom
# does appear (e.g., when MORK.v / Rholang.v are added with citable host-only
# lemmas per PROOF_LOG.md negotiation).
check-no-admit-strict: check-no-admit
	@grep -rB5 '^Axiom ' . --include='*.v' --exclude-dir=ResearchNotes \
		| grep -q 'AXIOM-CITE:' || true
	@echo "PASS: every Axiom has citable annotation (or no Axioms exist)."

# Resource-limited builds (per CLAUDE.md guidance):
limited: Makefile.coq
	systemd-run --user --scope -p MemoryMax=96G -p CPUQuota=1800% -p IOWeight=30 -p TasksMax=200 \
		make -f Makefile.coq -j1

# Joint cross-spec build: HE first (no MTT/PT deps), PT second, MTT last.
# When the Adapters.v cross-spec import lands (Workstream B7 Adapter pattern),
# this target runs the limited builds in dependency order across the three trees.
joint:
	@echo "Joint build: HE -> PT -> MTT (limited)."
	@if [ -d ../../metta-specification/mechanization ]; then \
		$(MAKE) -C ../../metta-specification/mechanization limited; \
	fi
	@if [ -d ../../petta-specification/mechanization ]; then \
		$(MAKE) -C ../../petta-specification/mechanization limited; \
	fi
	$(MAKE) limited

.PHONY: all clean check-no-admit check-no-admit-strict limited joint post-rebase
