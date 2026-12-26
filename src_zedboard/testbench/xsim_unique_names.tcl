# Sua nam loi cua xsim 2025.2 khi mo phong timing voi file tre (SDF) cua Vivado.
#
#  1. Tre day (INTERCONNECT) duoc gan theo ten la cua cell (vi du Q_reg[10]) thay
#     vi theo duong dan day du: cac cell trung ten bi dung chung mot tri so.
#     Cach sua: doi ten moi cell thanh ten duy nhat.
#
#  2. Tre day toi chan dang bus cua cell (DIADI, ADDRARDADDR... cua BRAM) bi bo
#     qua, coi nhu 0 ps.
#     Cach sua: chen vao tung bit mot cell XSIM_WIRE mang dung tri so tre do.
#
#  3. CARRY4 co cac chan DI, S, O, CO dang bus: tre rieng cua tung bit bi gop
#     thanh mot tri so chung.
#     Cach sua: thay bang XSIM_CARRY4, cung chuc nang, moi bit la mot chan rieng.
#
#  4. Khi nhieu cell lai cac bit cua cung mot bus va doi cung luc, moi bit deu bi
#     dung tre cua cell dau tien.
#     Cach sua: moi ngo ra cell co mot day rieng, sau do moi noi vao bus.
#
#  5. Khi testbench viet bang VHDL, tre cua OBUF noi thang ra cong bi bo qua, nen
#     ngo ra doi som hon that khoang 2,6 ns (goc cham).
#     Cach sua: nhu muc 4, cho ngo ra OBUF mot day rieng.
#
# Chi sua netlist (.v) va file tre (.sdf) ma Vivado sinh ra cho mo phong.
# Logic va so lieu tre giu nguyen. RTL va bitstream khong bi anh huong.
#
# Cach dung: Settings > Simulation > Compilation > xsim.compile.tcl.pre
# hoac: set_property xsim.compile.tcl.pre <duong dan file nay> [get_filesets sim_1]

namespace eval ::uniq {
  variable KW {module input output inout wire reg assign endmodule initial begin end parameter specify endspecify}

  # Do rong cac chan bus ngo vao cua tung loai cell
  variable BUSIN
  array set BUSIN {
    RAMB18E1 {ADDRARDADDR 14 ADDRBWRADDR 14 DIADI 16 DIBDI 16 DIPADIP 2 DIPBDIP 2 WEA 2 WEBWE 4}
    RAMB36E1 {ADDRARDADDR 16 ADDRBWRADDR 16 DIADI 32 DIBDI 32 DIPADIP 4 DIPBDIP 4 WEA 4 WEBWE 8}
    SRLC32E  {A 5}
    DSP48E1  {A 30 B 18 C 48 D 25 OPMODE 7 ALUMODE 4 INMODE 5 CARRYINSEL 3}
  }
  # Do rong cac chan bus ngo ra
  variable BUSOUT
  array set BUSOUT {
    RAMB18E1 {DOADO 16 DOBDO 16 DOPADOP 2 DOPBDOP 2}
    RAMB36E1 {DOADO 32 DOBDO 32 DOPADOP 4 DOPBDOP 4}
    DSP48E1  {P 48}
  }
  # Cac chan ngo ra mot bit
  variable OUT1 {O O5 O6 LO Q Q15 Q31 MC31}

  proc clean {s} { return [string trim [string trimleft $s "\\"]] }
  proc readfile {f} { set h [open $f r]; fconfigure $h -translation auto; set d [read $h]; close $h; return $d }
  # Bieu thuc co dung bit cua bus khong? Ten dang \abc[3] la mot day don, khong phai bus.
  proc hasbus {expr} { regsub -all {\\\S+ ?} $expr {} e; return [expr {[string first "\[" $e] >= 0}] }

  # Cac module thay the, dat o dau netlist
  proc models {} {
    set t "// XSIM_UNIQUE_NAMES\n`timescale 1 ps / 1 ps\n"
    append t "module XSIM_WIRE (output O, input I);\n  buf (O, I);\n"
    append t "  specify\n    (I => O) = (0:0:0, 0:0:0);\n  endspecify\nendmodule\n"
    append t "module XSIM_CARRY4 (output O0, O1, O2, O3, CO0, CO1, CO2, CO3,\n"
    append t "                    input CI, CYINIT, DI0, DI1, DI2, DI3, S0, S1, S2, S3);\n"
    append t "  parameter LOC = \"UNPLACED\";\n"
    append t "  wire c0 = CI | CYINIT;\n"
    for {set k 0} {$k < 4} {incr k} { append t "  wire c[expr {$k+1}] = S$k ? c$k : DI$k;\n  assign O$k = S$k ^ c$k;\n  assign CO$k = c[expr {$k+1}];\n" }
    append t "  specify\n"
    foreach o {0 1 2 3} {
      foreach out {O CO} {
        foreach in {CI CYINIT} { append t "    ($in => $out$o) = (0:0:0, 0:0:0);\n" }
        for {set k 0} {$k <= $o} {incr k} {
          append t "    (S$k => $out$o) = (0:0:0, 0:0:0);\n"
          if {$out eq "CO" || $k < $o} { append t "    (DI$k => $out$o) = (0:0:0, 0:0:0);\n" }
        }
      }
    }
    return [append t "    specparam PATHPULSE$ = 0;\n  endspecify\nendmodule\n"]
  }

  proc process {vfile sfile} {
    variable KW
    variable BUSIN
    variable BUSOUT
    variable OUT1
    set text [readfile $vfile]
    if {[string first "// XSIM_UNIQUE_NAMES" $text] >= 0} { puts "xsim_unique_names: $vfile da duoc xu ly truoc do"; return }
    set lines [split $text "\n"]
    foreach l $lines { if {[regexp {^module\s+(\S+)} $l -> m]} { set ismod($m) 1 } }

    # --- Buoc 1: doc netlist, dat ten moi cho moi cell la
    set cur ""; set n 0; set notif {}
    set total [llength $lines]
    for {set i 0} {$i < $total} {incr i} {
      set ln [lindex $lines $i]
      if {[string match "`ifndef GLBL*" $ln]} break
      if {[regexp {^\s*module\s+(\S+)} $ln -> cur]} {
        while {![regexp {\);\s*$} [lindex $lines $i]]} { incr i }
        set hdr($cur) $i
        continue
      }
      # Flip-flop ASYNC_REG co them dong "initial assign <ten cell>.notifier = 1'bx;"
      if {[regexp {^(\s*initial assign )(\\\S+ |[A-Za-z_][\w$]*)(\..*)$} $ln -> pre name post]} {
        lappend notif $i $cur $pre [clean $name] $post
        continue
      }
      if {$cur ne "" && [regexp {^  ([A-Za-z_][\w$]*)\s+(#\()?(.*)$} $ln -> type hash rest] && $type ni $KW} {
        set first $i
        if {$hash ne ""} {
          # TYPE #( tham so ... ))  roi ten instance o dong ke tiep
          while {![regexp {\)\)\s*$} [lindex $lines $i]]} { incr i }
          incr i
          regexp {^(\s*)(\\\S+ |[A-Za-z_][\w$]*)(.*)$} [lindex $lines $i] all pre name post
        } else {
          regexp {^(  [A-Za-z_][\w$]*\s+)(\\\S+ |[A-Za-z_][\w$]*)(.*)$} $ln all pre name post
        }
        set name [clean $name]
        if {[info exists ismod($type)]} {
          incr used($type); lappend child($cur) $name $type
        } else {
          set new [format "u%05d_%s" $n [regsub -all {\W} $name _]]; incr n
          lappend leaf($cur) $name $new; set lmap($cur,$name) $new
          lset lines $i "$pre$new $post"
          if {$type eq "CARRY4"} { lset lines $first [regsub {^  CARRY4} [lindex $lines $first] {  XSIM_CARRY4}] }
          set cell($cur,$name) [list $cur $type $new $i]
        }
        continue
      }
      if {[string match "*endmodule*" $ln]} { set cur "" }
    }
    foreach {i m pre name post} $notif { lset lines $i "$pre$lmap($m,$name)$post" }
    foreach m [array names used] { if {$used($m) > 1} { error "module $m duoc dung $used($m) lan, chua ho tro" } }

    # --- Buoc 2: duong dan day du cu -> moi
    set top ""
    foreach m [array names ismod] { if {$m ne "glbl" && ![info exists used($m)]} { lappend top $m } }
    if {[llength $top] != 1} { error "khong xac dinh duoc module top: $top" }
    set stack [list [list $top ""]]
    while {[llength $stack]} {
      lassign [lindex $stack end] m path; set stack [lrange $stack 0 end-1]
      if {[info exists leaf($m)]}  { foreach {a b} $leaf($m)  { set map($path$a) $path$b; set own($path$a) "$m,$a" } }
      if {[info exists child($m)]} { foreach {a t} $child($m) { lappend stack [list $t "$path$a/"] } }
    }

    # --- Buoc 3: file SDF. Tre toi chan bus duoc chuyen thanh tre cua cell XSIM_WIRE
    set miss 0; set nbus 0; set wirecells {}; set sdfout {}; set topcell -1; set lastcell 0; set carry 0
    foreach ln [split [readfile $sfile] "\n"] {
      if {[regexp {^(\s*\(INSTANCE )(\S+)(\)\s*)$} $ln -> a p b]} {
        set k [string map {"\\" ""} $p]
        if {[info exists map($k)]} { set ln "$a$map($k)$b" } else { incr miss }
      } elseif {[regexp {^(\s*\(INTERCONNECT )(\S+) (\S+)( .*)$} $ln -> a p q b]} {
        set skip 0
        foreach v {p q} {
          set k [string map {"\\" ""} [set $v]]; set c [string last "/" $k]
          if {$c < 0} continue
          set path [string range $k 0 [expr {$c-1}]]; set pin [string range $k [expr {$c+1}] end]
          if {![info exists map($path)]} { incr miss; continue }
          set type [lindex $cell($own($path)) 1]
          if {$type eq "CARRY4"} { regsub {\[(\d)\]$} $pin {\1} pin }
          set $v "$map($path)/$pin"
          if {$v eq "q" && [info exists BUSIN($type)] && [regexp {^(\w+)\[(\d+)\]$} $pin -> port bit]
              && [dict exists $BUSIN($type) $port] && [regexp {[1-9]} $b]} {
            lappend busdly($own($path)) $port $bit
            set d [string range [string trim $b] 0 end-1]
            lappend wirecells "(CELL (CELLTYPE \"XSIM_WIRE\") (INSTANCE $map($path)__${port}_$bit) (DELAY (ABSOLUTE (IOPATH I O $d))))"
            incr nbus; set skip 1
          }
        }
        if {$skip} continue
        set ln "$a$p $q$b"
      } elseif {[regexp {^\s*\(CELLTYPE "([^"]+)"\)} $ln -> type]} {
        set carry [expr {$type eq "CARRY4"}]
        if {$carry} { regsub {"CARRY4"} $ln {"XSIM_CARRY4"} ln }
      } elseif {$carry && [regexp {^(\s*\(IOPATH )(\S+) (\S+)( .*)$} $ln -> a p q b]} {
        regsub {\[(\d)\]$} $p {\1} p; regsub {\[(\d)\]$} $q {\1} q
        set ln "$a$p $q$b"
      } elseif {[regexp {^\s*\(CELL\s*$} $ln]} {
        set lastcell [llength $sdfout]
      } elseif {[regexp {^\s*\(INSTANCE\s*\)\s*$} $ln]} {
        set topcell $lastcell
      }
      lappend sdfout $ln
    }
    if {$miss > 0} { error "$miss tham chieu trong SDF khong khop netlist, giu nguyen file cu" }
    if {$topcell < 0} { error "khong tim thay cell top trong SDF, giu nguyen file cu" }
    set sdfout [concat [lrange $sdfout 0 [expr {$topcell-1}]] $wirecells [lrange $sdfout $topcell end]]

    # --- Buoc 4: sua chan cua tung cell trong netlist
    set ncarry 0; set nout 0
    foreach key [array names cell] {
      lassign $cell($key) m type new i
      array unset bits
      if {[info exists busdly($key)]} { foreach {port bit} $busdly($key) { lappend bits($port) $bit } }
      if {$type eq "CARRY4"} { incr ncarry }
      set add ""
      while 1 {
        incr i
        set ln [lindex $lines $i]
        set last [regexp {\);\s*$} $ln]
        if {[regexp {^(\s*\(?)\.(\w+)\((.*)\)(,|\);)\s*$} $ln -> pre port expr suf]} {
          set s ${new}__$port
          if {$type eq "CARRY4" && $port in {DI S}} {
            append decl($m) "\n  wire \[3:0\] $s;"
            append add "\n  assign $s = $expr;"
            lset lines $i "$pre.${port}0($s\[0\]), .${port}1($s\[1\]), .${port}2($s\[2\]), .${port}3($s\[3\])$suf"
          } elseif {$type eq "CARRY4" && $port in {O CO} && $expr ne ""} {
            append decl($m) "\n  wire ${s}_0, ${s}_1, ${s}_2, ${s}_3;"
            append add "\n  assign $expr = {${s}_3, ${s}_2, ${s}_1, ${s}_0};"
            lset lines $i "$pre.${port}0(${s}_0), .${port}1(${s}_1), .${port}2(${s}_2), .${port}3(${s}_3)$suf"
          } elseif {[info exists bits($port)]} {
            set w [dict get $BUSIN($type) $port]; set conn {}
            append decl($m) "\n  wire \[[expr {$w-1}]:0\] $s;"
            append add "\n  assign $s = $expr;"
            for {set k [expr {$w-1}]} {$k >= 0} {incr k -1} {
              if {$k in $bits($port)} {
                append decl($m) "\n  wire ${s}_d$k;"
                append add "\n  XSIM_WIRE ${s}_$k (.O(${s}_d$k), .I($s\[$k\]));"
                lappend conn ${s}_d$k
              } else {
                lappend conn "$s\[$k\]"
              }
            }
            lset lines $i "$pre.${port}({[join $conn ", "]})$suf"
            unset bits($port)
          } elseif {$port in $OUT1 && ([hasbus $expr] || [string match OBUF* $type])} {
            append decl($m) "\n  wire $s;"
            append add "\n  assign $expr = $s;"
            lset lines $i "$pre.${port}($s)$suf"
            incr nout
          } elseif {[info exists BUSOUT($type)] && [dict exists $BUSOUT($type) $port] && $expr ne ""} {
            append decl($m) "\n  wire \[[expr {[dict get $BUSOUT($type) $port]-1}]:0\] $s;"
            append add "\n  assign $expr = $s;"
            lset lines $i "$pre.${port}($s)$suf"
            incr nout
          }
        }
        if {$last} break
      }
      if {[array size bits]} { error "khong tim thay chan [array names bits] cua $new" }
      if {$add ne ""} { lset lines $i "[lindex $lines $i]$add" }
    }
    foreach m [array names decl] { lset lines $hdr($m) "[lindex $lines $hdr($m)]$decl($m)" }

    set h [open "$sfile.new" w]; fconfigure $h -translation lf
    puts -nonewline $h [join $sdfout "\n"]; close $h
    set h [open "$vfile.new" w]; fconfigure $h -translation lf
    puts -nonewline $h "[models][join $lines "\n"]"; close $h
    file rename -force "$vfile.new" $vfile
    file rename -force "$sfile.new" $sfile
    puts "xsim_unique_names: doi ten $n cell, $nbus chan bus co tre day, $ncarry CARRY4, $nout ngo ra tach day rieng"
  }
}

# Neu file nay nam trong sim_1, Vivado con goi no lan nua khi mo phong da chay.
# Luc do netlist da bien dich xong nen bo qua.
if {![catch {current_sim -quiet} _sim] && $_sim ne ""} { return }

set _files [glob -nocomplain *_time_impl.v *_time_synth.v]
foreach _v $_files {
  set _s "[file rootname $_v].sdf"
  if {[file exists $_s]} { ::uniq::process $_v $_s }
}
if {![llength $_files]} { puts "xsim_unique_names: khong phai mo phong timing, bo qua" }
