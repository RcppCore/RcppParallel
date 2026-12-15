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

ci <- nzchar(Sys.getenv("CI")) || identical(Sys.getenv("NOT_CRAN"), "true")

# for TBB, the fix is a patch to the bundled sources; a TBB supplied through
# TBB_LIB, whether at configure time or in the environment when the package
# was loaded, is not ours to patch, and on Windows would not pass
bundled <- TBB_ENABLED && identical(tbbLibraryPath(), archSystemFile("lib"))
backends <- c("tinythread", if (bundled) "tbb")

for (backend in backends) {

   Sys.setenv(RCPP_PARALLEL_BACKEND = backend)
   result <- x87ControlWords(100000L, 100L)

   if (result$caller < 0L) {
      writeLines("No x87 control word on this architecture; skipping.")
      break
   }

   offThread <- sum(result$offThread)
   fmt <- "[%s] caller control word 0x%04X; %d elements computed off the calling thread"
   writeLines(sprintf(fmt, backend, result$caller, offThread))

   # if the calling thread did all of the work, there is nothing to compare.
   # that is expected with a single core, but anywhere else it would mean this
   # test had quietly stopped testing; CI machines are where we can insist
   if (offThread == 0L) {
      assert(!ci || defaultNumThreads() < 2L)
      writeLines(sprintf("[%s] no worker threads took part; skipping.", backend))
      next
   }

   assert(all(result$words == result$caller))

}
