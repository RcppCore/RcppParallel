/**
 * Report the x87 control word seen by the calling thread, and by each
 * thread that runs part of a parallelFor().
 */

#include <Rcpp.h>
#include <RcppParallel.h>

#include <thread>

// [[Rcpp::depends(RcppParallel)]]
using namespace RcppParallel;
using namespace Rcpp;

#if defined(__GNUC__) && (defined(__i386__) || defined(__x86_64__))

static inline int x87ControlWord() {
   unsigned short word;
   __asm__ __volatile__("fnstcw %0" : "=m"(word));
   return word;
}

struct ControlWordWorker : public Worker
{
   RVector<int> words;
   RVector<int> offThread;
   std::thread::id caller;

   ControlWordWorker(IntegerVector words, IntegerVector offThread)
      : words(words), offThread(offThread), caller(std::this_thread::get_id())
   {
   }

   void operator()(std::size_t begin, std::size_t end) {

      int word = x87ControlWord();
      int off = std::this_thread::get_id() != caller;

      // chunks that finish instantly all get run by the calling thread;
      // take long enough that the scheduler hands some to other threads
      volatile double sink = 0.0;
      for (int k = 0; k < 20000; k++)
         sink = sink + k;

      for (std::size_t i = begin; i < end; i++) {
         words[i] = word;
         offThread[i] = off;
      }
   }
};

// [[Rcpp::export]]
SEXP x87ControlWords(int n, int grainSize) {

   IntegerVector words(n);
   IntegerVector offThread(n);
   ControlWordWorker worker(words, offThread);

   parallelFor(0, n, worker, grainSize);

   return List::create(
      Named("caller") = x87ControlWord(),
      Named("words") = words,
      Named("offThread") = offThread
   );
}

#else

// [[Rcpp::export]]
SEXP x87ControlWords(int n, int grainSize) {
   return R_NilValue;
}

#endif
