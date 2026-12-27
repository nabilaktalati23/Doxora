#!/usr/bin/env bash
cd /c/Projects/Doxora/spikes/ocr_compare
for id in tess_best_bylang tess_fast_all3 tess_fast_stress; do bash tool/run_plan.sh tess $id 900; done
