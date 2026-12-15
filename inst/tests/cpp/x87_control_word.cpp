/**
 * Report the x87 control word seen by the calling thread, and by each
 * thread that runs part of a parallelFor().
 */

#include <Rcpp.h>
#include <RcppParallel.h>

#include <atomic>
#include <chrono>
#include <thread>

// [[Rcpp::depends(RcppParallel)]]
using namespace RcppParallel;
using namespace Rcpp;

// -1 where there is no x87 control word to read
static inline int x87ControlWord() {
#if defined(__GNUC__) && (defined(__i386__) || defined(__x86_64__))
   unsigned short word;
   __asm__ __volatile__("fnstcw %0" : "=m"(word));
   return word;
#else
   return -1;
#endif
}

struct ControlWordWorker : public Worker
{
   RVector<int> words;
   RVector<int> offThread;
   std::thread::id caller;
   std::atomic<bool> workerSeen;
   std::atomic<bool> gaveUp;

   ControlWordWorker(IntegerVector words, IntegerVector offThread)
      : words(words),
        offThread(offThread),
        caller(std::this_thread::get_id()),
        workerSeen(false),
        gaveUp(false)
   {
   }

   // Left to itself, the calling thread can finish the whole range before
   // another thread has woken up, leaving nothing to compare. Hold it back
   // until one has started on the range -- or until it is clear that none
   // will, as when there is only one core to run on.
   void awaitWorker() {

      using namespace std::chrono;
      steady_clock::time_point deadline = steady_clock::now() + seconds(5);

      while (!workerSeen && !gaveUp) {
         if (steady_clock::now() > deadline)
            gaveUp = true;
         else
            std::this_thread::sleep_for(milliseconds(1));
      }
   }

   void operator()(std::size_t begin, std::size_t end) {

      int word = x87ControlWord();
      bool off = std::this_thread::get_id() != caller;

      if (off)
         workerSeen = true;
      else
         awaitWorker();

      for (std::size_t i = begin; i < end; i++) {
         words[i] = word;
         offThread[i] = off;
      }
   }
};

// [[Rcpp::export]]
List x87ControlWords(int n, int grainSize) {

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
