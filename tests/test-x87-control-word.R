# Check that TBB worker threads run with the calling thread's x87 control word.
#
# On Windows, R's main thread uses 64-bit x87 precision, while new threads
# start at 53-bit. MinGW's exp(), erfc() and others are x87 code whose results
# depend on that setting, so a worker left at the default computes slightly
# different values from the calling thread, and a parallelFor() no longer
# matches the equivalent serial loop.
#
# https://github.com/miraisolutions/rTRNG/issues/43

# the tinythread backend does not carry the control word over
Sys.setenv(RCPP_PARALLEL_BACKEND = "tbb")

RcppParallel:::test_init()

if (!TBB_ENABLED) {
   writeLines("TBB is not enabled; skipping x87 control word test.")
   quit(save = "no")
}

Rcpp::sourceCpp(system.file("tests/cpp/x87_control_word.cpp", package = "RcppParallel"))

setThreadOptions(numThreads = 2L)
result <- x87ControlWords(100000L, 100L)

if (result$caller < 0L) {
   writeLines("No x87 control word on this architecture; skipping.")
   quit(save = "no")
}

writeLines(sprintf("Caller control word: 0x%04X", result$caller))
writeLines(sprintf("Elements computed off the calling thread: %d", sum(result$offThread)))

assert(all(result$words == result$caller))
