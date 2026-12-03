set probe /home/a7048/ualink-c37-20261202-r1/probes/ma_x3_optical_pl_export_probe.tcl
set dcp /home/a7048/ualink-c37-20261202-r1/build/physical/routed.dcp
set output /home/a7048/ualink-c37-20261202-r1/negative-must-not-exist
set argc 4
set argv [list $dcp [string repeat 0 64] route $output]
if {![catch {source $probe} message] || $message ne "DCP identity mismatch" || [file exists $output]} {error "bad SHA gate did not reject"}
puts PASS_WRONG_DCP_SHA_REJECTED_BEFORE_OUTPUT
set argv [list $dcp a8f2f088a42c3f0101b7650b8305d30c073633fc44db0b699b6b4a66cc778d3c invalid $output]
if {![catch {source $probe} message] || ![string match {*explicit stage*} $message] || [file exists $output]} {error "bad stage gate did not reject"}
puts PASS_INVALID_STAGE_REJECTED_BEFORE_OUTPUT
set argc 2
set argv [list $dcp /home/a7048/ualink-c37-20261202-r1/hold-census-r2]
if {![catch {source /home/a7048/ualink-c37-20261202-r1/probes/ma_x3_optical_full_hold_audit_r2.tcl} message] || $message ne "fresh output required"} {error "audit overwrote existing output"}
puts PASS_EXISTING_AUDIT_OUTPUT_REJECTED
exit
