#!/bin/bash
# Run run-benchmarks.sh [start_test_num] [short]
#

export LC_NUMERIC=

if test -z "$GCC$GCC_O0$CLANG$PCC$CPROC$CPARSER$TCC$LACC$CHIBICC$CCOMP$EMCC$WASI_CLANG$C2M$IR$RCC"; then
  GCC=gcc
  GCC_O0=gcc
  CLANG=clang
  PCC=pcc
  CPROC=cproc
  CPARSER=cparser
  TCC=tcc
  LACC=lacc
  CHIBICC=chibicc
  CCOMP=ccomp
  EMCC=emcc
  WASI_CLANG=wasi-clang
  WASMER=wasmer
  WASMTIME=wasmtime
  C2M=c2m
  IR=ir
  RCC=rcc
fi

srcdir=`dirname $0`
tempc=__c-bench-temp.c
temp=__c-bench-temp.out
temp2=__c-bench-temp2.out
temp3=__c-bench-temp3.out
errf=__c-bench-temp.err

if test x`echo -n` != "x-n";then NECHO="echo -n"; else NECHO=printf; fi

rm -f $temp3

percent () {
    val=`awk "BEGIN {if ($2==0) print \"Inf\"; else printf \"%.2f\n\", $1/$2;}"`
    echo "$val"x
    echo "$3:$val" >>$temp3
}

skip () {
    l=$1
    n=$2
    while test $l -le $n; do $NECHO " "; l=`expr $l + 1`; done
}

print_time() {
    title="$1"
    secs=$2
    if test "x$NECHO" = x; then
	echo $title:
	echo "   " $secs
    else
	n=$title:
	$NECHO "$n"
	skip ${#n} 40
	$NECHO "$secs"
	skip ${#secs} 10
        echo " " `percent $base_time $secs "$title"`
    fi
}

run () {
  title=$1
  preparation=$2
  program=$3
  expect_out=$4
  inputf=$5
  flag=$6
  ok=
  if test x"$preparation" != x; then
    sh -c "$preparation" 2>$errf
    if test $? != 0; then echo "$2": FAIL; cat $errf; return 1; fi
  fi
  if test x$inputf = x; then inputf=/dev/null;fi
  if (time -p $program < $inputf) >$temp 2>$temp2; then
      ok=y
      if test x$short == xshort; then
        (time -p $program < $inputf) >$temp 2>>$temp2
        (time -p $program < $inputf) >$temp 2>>$temp2
      fi
  fi
  if test x$ok = x;then echo $program: FAILED; return 1; fi
  if test x$bench = x./oggenc; then
    if ! cmp ./oggenc.expect ./tmp.ogg; then
      rm -f ./tmp.ogg
      echo Unexpected output: tmp.ogg
      return 1
    fi
    rm -f ./tmp.ogg
  elif test x$expect_out != x && ! cmp $expect_out $temp; then
    echo Unexpected output:
    diff -up $expect_out $temp
    return 1
  fi
  secs=`grep -E 'user[ 	]*[0-9]' $temp2 | sed s/.*user// | sed s/\\t// | sort -n | head -1`
  if test x$flag != x;then base_time=$secs;fi
  print_time "$title" $secs
}

runbench () {
  bench=$1
  arg=$2
  base_time=0.01
  inputf=
  if test -f $bench.expect; then expect_out=$bench.expect; else expect_out=; fi
  cat >$tempc <<EOF
  #include <stdio.h>
  int main (void) {printf ("hi\n"); return 0;}
EOF
  first=first
  if test -n "$GCC" && $GCC $tempc >/dev/null 2>&1; then
      run "gcc -O2" "$GCC -std=c99 -O2 -D_POSIX_C_SOURCE=200809L -I$srcdir -I. $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      if test x$short != xshort && test -n "$GCC_O0"; then
	 run "gcc -O0" "$GCC_O0 -std=c99 -O0 -D_POSIX_C_SOURCE=200809L -I$srcdir -I. $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf"
      fi
      first=
  fi
  if test x$short != xshort && test -n "$CLANG" && $CLANG $tempc >/dev/null 2>&1; then
      run "clang -O2" "$CLANG -std=c99 -O2 -D_POSIX_C_SOURCE=200809L -I$srcdir -I. $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$PCC" && $PCC $tempc >/dev/null 2>&1; then
      run "pcc -O" "$PCC -O $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$CPROC" && $CPROC $tempc >/dev/null 2>&1; then
      run "cproc" "$CPROC $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$CPARSER" && $CPARSER $tempc >/dev/null 2>&1; then
      run "cparser -O3" "$CPARSER -O3 $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$TCC" && $TCC $tempc >/dev/null 2>&1; then
      run "tcc" "$TCC -std=c11 -I$srcdir -I. $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$LACC" && $LACC $tempc >/dev/null 2>&1; then
      run "lacc -O3" "$LACC -O3 $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$CHIBICC" && CHIBICC $tempc >/dev/null 2>&1; then
      run "chibicc" "$CHIBICC $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && test -n "$CCOMP" && $CCOMP $tempc >/dev/null 2>&1; then
      run "ccomp -O3" "$CCOMP -O3 $bench.c -lm" "./a.out $arg" "$expect_out" "$inputf" $first
      first=
  fi
  if test x$short != xshort && ! grep -F setjmp.h $bench.c >/dev/null 2>&1; then
    if test -n "$EMCC" && test -n "$WASMER" && $EMCC $tempc -s STANDALONE_WASM >/dev/null 2>&1 && $WASMER run ./a.out.wasm >/dev/null 2>&1; then
      run "emcc/wasmer" "$EMCC -s STANDALONE_WASM -s TOTAL_MEMORY=200mb $bench.c" "$WASMER run ./a.out.wasm -- $arg" "$expect_out" "$inputf" $first
    fi
    if test -n "$EMCC" && test -n "$WASMER" && $EMCC $tempc -s STANDALONE_WASM >/dev/null 2>&1 && $WASMER run ./a.out.wasm >/dev/null 2>&1; then
      run "emcc -O2/wasmer" "$EMCC -O2 -s STANDALONE_WASM -s TOTAL_MEMORY=200mb $bench.c" "$WASMER run ./a.out.wasm -- $arg" "$expect_out" "$inputf" $first
    fi
    if test -n "$WASI_CLANG" && test -n "$WASMER" && $WASI_CLANG $tempc >/dev/null 2>&1 && $WASMER run --backend=singlepass ./a.out >/dev/null 2>&1; then
      run "wasi -O2/wasmer singlepass" "$WASI_CLANG -O2 $bench.c" "$WASMER run --backend=singlepass ./a.out -- $arg" "$expect_out" "$inputf" $first
    fi
    if test -n "$WASI_CLANG" && test -n "$WASMER" && $WASI_CLANG $tempc >/dev/null 2>&1 && $WASMER run --backend=cranelift ./a.out >/dev/null 2>&1; then
      run "wasi -O2/wasmer cranelift" "$WASI_CLANG -O2 $bench.c" "$WASMER run --backend=cranelift ./a.out -- $arg" "$expect_out" "$inputf" $first
    fi
    if test -n "$WASI_CLANG" && test -n "$WASMER" && $WASI_CLANG $tempc >/dev/null 2>&1 && $WASMER run --backend=llvm ./a.out >/dev/null 2>&1; then
      run "wasi -O2/wasmer LLVM" "$WASI_CLANG -O2 $bench.c" "$WASMER run --backend=llvm ./a.out -- $arg" "$expect_out" "$inputf" $first
    fi
    if test -n "$WASI_CLANG" && test -n "$WASTIME" && $WASI_CLANG $tempc >/dev/null 2>&1 && $WASMTIME --help >/dev/null 2>&1; then
      run "wasi -O0/wasmtime" "$WASI_CLANG -O0 $bench.c" "$WASMTIME ./a.out -- $arg" "$expect_out" "$inputf" $first
    fi
    if test -n "$WASI_CLANG" && test -n "$WASTIME" && $WASI_CLANG $tempc >/dev/null 2>&1 && $WASMTIME --help >/dev/null 2>&1; then
      run "wasi -O2/wasmtime" "$WASI_CLANG -O2 $bench.c" "$WASMTIME ./a.out -- $arg" "$expect_out" "$inputf" $first
    fi
  fi
  if test x$short != xshort && test -n "$C2M" && $C2M -h >/dev/null 2>&1; then
    run "c2m -eg" "" "$C2M -I$srcdir -I. $bench.c -eg $arg" "$expect_out" "$inputf" $first
  fi
  if test x$short != xshort && test -n "$C2M" && $C2M -h >/dev/null 2>&1; then
    run "c2m -eb" "" "$C2M -I$srcdir -I. $bench.c -eb $arg" "$expect_out" "$inputf" $first
  fi
  #if test x$short != xshort && test -n "$C2M" && $C2M -h >/dev/null 2>&1; then
  #  run "c2m -ei" "" "$C2M -I$srcdir -I. $bench.c -ei $arg" "$expect_out" "$inputf"
  #fi
  if test x$short != xshort && test -n "$IR" && $CLANG $tempc >/dev/null 2>&1 && $IR --help >/dev/null 2>&1; then
    run "ir/clang" "clang -Wno-everything -O -Xclang -disable-lifetime-markers -Xclang -disable-llvm-passes -w -c -emit-llvm -S -o tmp.ll $bench.c" "$IR --llvm-asm tmp.ll --run $arg" "$expect_out" "$inputf" $first
  fi
  if test x$short != xshort && test -n "$RCC" && $RCC --help >/dev/null 2>&1; then
    run "rcc" "" "$RCC -O2 $bench.c --run $arg" "$expect_out" "$inputf" $first
  fi
  rm -f ./a.out ./tmp.ll
}

start_bench_num=$1
if echo $start_bench_num | grep -E [0-9]+ >/dev/null; then
  shift
elif test x$start_bench_num = x || (echo $start_bench_num | grep -E -v [0-9]+ >/dev/null); then
  start_bench_num=0
fi
short=$1

bench_num=0
for bench in array binary-trees except funnkuch-reduce hash hash2 heapsort lists matrix method-call mandelbrot nbody sieve spectral-norm strcat oggenc gzip bzip2 minilua # ackermann fib random
do
    if test $bench_num -ge $start_bench_num; then
	b=$srcdir/$bench
	if test -f $b.arg; then arg=`sh $b.arg`; else arg=; fi
	echo "+++++ $bench_num:$bench $arg +++++"
	runbench $b "$arg"
    fi
    bench_num=`expr $bench_num + 1`
done

echo ============AVERAGE:=========
IFS=$'\n'
for i in `awk -F: '{print $1}' $temp3|sort|uniq`; do
    unset IFS
    s="$i:"
    $NECHO "$s"
    skip ${#s} 53
    awk -F: -v name="$i" "name==\$1 {f = f + \$2; n++} END {printf \"%0.2fx\n\", f / n;}" < $temp3
done

echo ============GEOMEAN:=========
IFS=$'\n'
for i in `awk -F: '{print $1}' $temp3|sort|uniq`; do
    unset IFS
    s="$i:"
    $NECHO "$s"
    skip ${#s} 53
    awk -F: -v name="$i" "BEGIN {f = 1.0} name==\$1 {f = f * \$2; n++} END {printf \"%0.2fx\n\", f ^  (1.0/n);}" < $temp3
done

rm -f $tempc $temp $temp2 $temp3 $errf ./a.out.wasm ./a.out.js
