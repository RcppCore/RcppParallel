# Check that worker threads run with the calling thread's x87 control word.
#
# On Windows, R's main thread uses 64-bit x87 precision, while new threads
# start at 53-bit. MinGW's exp(), erfc() and others are x87 code whose results
# depend on that setting, so a worker left at the default computes slightly
# different values from the calling thread, and a parallelFor() no longer
# matches the equivalent serial loop.
#
# https://github.com/miraisolutions/rTRNG/issues/43

RcppParallel:::test_init()

Rcpp::sourceCpp(system.file("tests/cpp/x87_control_word.cpp", package = "RcppParallel"))

setThreadOptions(numThreads = 2L)

backends <- c("tinythread", if (TBB_ENABLED) "tbb")
for (backend in backends) {

   Sys.setenv(RCPP_PARALLEL_BACKEND = backend)
   result <- x87ControlWords(100000L, 100L)

   if (result$caller < 0L) {
      writeLines("No x87 control word on this architecture; skipping.")
      break
   }

   fmt <- "[%s] caller control word 0x%04X; %d elements computed off the calling thread"
   writeLines(sprintf(fmt, backend, result$caller, sum(result$offThread)))

   assert(all(result$words == result$caller))

}
