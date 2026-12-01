with timeout of 180 seconds
tell application "OmniGraffle"
activate
set d to open POSIX file "/Users/ben/work/UALink/docs/architecture/UALink_System_Architecture_and_Flows.graffle"
set canvas of front window to canvas 1 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/01_Core_Architecture.png" with properties {drawsbackground:true}
set canvas of front window to canvas 2 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/02_Physical_Interface.png" with properties {drawsbackground:true}
set canvas of front window to canvas 3 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/03_System_Architecture.png" with properties {drawsbackground:true}
set canvas of front window to canvas 4 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/04_FPGA_Test_Shell.png" with properties {drawsbackground:true}
set canvas of front window to canvas 5 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/05_Host_Software.png" with properties {drawsbackground:true}
set canvas of front window to canvas 6 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/06_End_to_End_Flow.png" with properties {drawsbackground:true}
set canvas of front window to canvas 7 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/07_Fault_Recovery_Flow.png" with properties {drawsbackground:true}
set canvas of front window to canvas 8 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/08_Test_Run_State_Machine.png" with properties {drawsbackground:true}
set canvas of front window to canvas 9 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/09_Implementation_and_Verification.png" with properties {drawsbackground:true}
set canvas of front window to canvas 10 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/10_Buffer_and_Optical.png" with properties {drawsbackground:true}
set canvas of front window to canvas 11 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/11_App_Admission.png" with properties {drawsbackground:true}
set canvas of front window to canvas 12 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/12_TL.png" with properties {drawsbackground:true}
set canvas of front window to canvas 13 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/13_DL_Replay.png" with properties {drawsbackground:true}
set canvas of front window to canvas 14 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/14_DDR_Buffer.png" with properties {drawsbackground:true}
set canvas of front window to canvas 15 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/15_Optical.png" with properties {drawsbackground:true}
set canvas of front window to canvas 16 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/16_Management.png" with properties {drawsbackground:true}
set canvas of front window to canvas 17 of d
export d as "PNG" scope current canvas to POSIX file "/Users/ben/work/UALink/docs/assets/17_Test_Engine.png" with properties {drawsbackground:true}
set canvas of front window to canvas 3 of d
set zoom of front window to 0.5
set selection of front window to {}
save d
return {path of d, count of canvases of d}
end tell
end timeout
