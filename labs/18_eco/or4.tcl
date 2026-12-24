# Replace the slow OR gate g4798 by two NOR gates and a NAND gate. Run it after: pnr.sh open first 6
setEcoMode -batchMode false -updateTiming false -refinePlace false
set C sky130_fd_sc_hd__

# 1. Remember which net is at which pin, and where the gate stands
set gate [dbGet top.insts.name g4798 -p]
foreach t [dbGet $gate.instTerms] { set N([file tail [dbGet $t.name]]) [dbGet $t.net.name] }
set place [lindex [dbGet $gate.pt] 0]

# 2. Take it out and add the three new gates and the two nets between them
deleteInst g4798
addNet eco_ab
addNet eco_cd
addInst -cell ${C}nor2_1  -inst eco_nor_ab -loc $place
addInst -cell ${C}nor2_1  -inst eco_nor_cd -loc $place
addInst -cell ${C}nand2_1 -inst eco_nand   -loc $place

# 3. Connect them
foreach {inst pin net} [list eco_nor_ab A $N(A)  eco_nor_ab B $N(B)  eco_nor_ab Y eco_ab \
                             eco_nor_cd A $N(C)  eco_nor_cd B $N(D)  eco_nor_cd Y eco_cd \
                             eco_nand A eco_ab   eco_nand B eco_cd   eco_nand Y $N(X)] { attachTerm $inst $pin $net }
globalNetConnect VPWR -type pgpin -pin VPWR -inst *
globalNetConnect VGND -type pgpin -pin VGND -inst *

# 4. Find free places nearby, and route what is open
refinePlace -eco true
ecoRoute

# 5. Check
verify_drc
verifyConnectivity -type regular
timeDesign -postRoute -outDir eco -prefix eco
report_timing -through [get_pins eco_nand/Y]
