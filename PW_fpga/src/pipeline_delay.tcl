# Tong hop do tre cua tung tang pipeline sau implementation.
#
# Cach dung: mo project, chay xong implementation, go vao Tcl Console:
#     source <duong dan>/src/pipeline_delay.tcl
# Bang ket qua in ra Tcl Console va luu vao pipeline_delay.txt trong thu muc project.
# Script chi doc ket qua timing, khong sua thiet ke.

# 1. Mo thiet ke da di day (impl_1)
open_run impl_1

# 2. Moi tang gom: nhip, ten, cac thanh ghi dau, cac thanh ghi cuoi
#    Nhip 2 nam ben trong BRAM nen khong co duong di day de do
set DP U_CORE/U_DP
set STAGES {
  {0  "Bo dem -> R_AX, R_AW, R_AY" {U_INC_*/R_*/*}              {R_AX/* R_AW/* R_AY/*}}
  {1  "R_AX, R_AW -> BRAM"         {R_AX/* R_AW/*}              {U_XMEM/* U_WMEM/*}}
  {3  "BRAM -> R_XWord, R_WWord"   {U_XMEM/* U_WMEM/*}          {MAC_*/R_?Word/*}}
  {4  "Nhan 4x2 -> R_ML, R_MH"     {MAC_*/R_?Word/*}            {MAC_*/U_P?/U_M?/R_M?/*}}
  {5  "ML + MH -> R_M0..R_M3"      {MAC_*/U_P?/U_M?/R_M?/*}     {MAC_*/U_P?/R_M?/*}}
  {6  "Cong M -> R_SL, R_SH"       {MAC_*/U_P?/R_M?/*}          {MAC_*/U_P?/R_S?/*}}
  {7  "SL + SH -> R_P0..R_P3"      {MAC_*/U_P?/R_S?/*}          {MAC_*/R_P?/*}}
  {8  "Cong P -> R_S0, R_S1"       {MAC_*/R_P?/*}               {MAC_*/R_S0/* MAC_*/R_S1/*}}
  {9  "S0 + S1 -> R_S2"            {MAC_*/R_S0/* MAC_*/R_S1/*}  {MAC_*/R_S2/*}}
  {10 "S2 + ACC -> R_ACC"          {MAC_*/R_S2/* MAC_*/R_ACC/*} {MAC_*/R_ACC/*}}
  {11 "R_ACC -> BRAM Y"            {MAC_*/R_ACC/*}              {U_YMEM/*}}
}

# 3. Lay cac phan tu co clock (D-FF, SRL, BRAM) theo ten
proc seq_cells {patterns} {
  global DP
  set names {}
  foreach p $patterns { lappend names $DP/$p }
  return [get_cells -quiet $names -filter {IS_SEQUENTIAL}]
}

# 4. Voi moi tang, tim duong co slack nho nhat va doc do tre cua no
set period [get_property PERIOD [get_clocks core_clk]]
set fmt "%-5s%-32s%8s%8s%8s%6s%8s"
set lines [list [format $fmt Nhip "Duong du lieu" Tong Logic Day Muc Slack]]
foreach s $STAGES {
  lassign $s nhip name from to
  set p [get_timing_paths -setup -max_paths 1 \
           -from [seq_cells $from] -to [seq_cells $to]]
  if {$p eq ""} { lappend lines "$nhip $name: khong tim thay duong"; continue }
  lappend lines [format "%-5s%-32s%8.3f%8.3f%8.3f%6d%8.3f" $nhip $name \
    [get_property DATAPATH_DELAY $p]     [get_property DATAPATH_LOGIC_DELAY $p] \
    [get_property DATAPATH_NET_DELAY $p] [get_property LOGIC_LEVELS $p] \
    [get_property SLACK $p]]
}
lappend lines "Chu ky clock: $period ns. Don vi: ns. Muc = so muc logic."

# 5. In bang va luu ra file
puts [join $lines \n]
set out [file join [get_property DIRECTORY [current_project]] pipeline_delay.txt]
set f [open $out w]
puts $f [join $lines \n]
close $f
puts "Da luu: $out"
