## RcppParallel 6.2.2

This is a patch release with a single fix, for a regression in RcppParallel
that causes the check ERRORs currently reported for the reverse dependency
rTRNG on the Windows flavors.

### Worker threads and x87 precision on Windows

On Windows, R runs with 64-bit x87 precision, while Windows starts new threads
at 53-bit. MinGW's `long double` arithmetic and parts of its math library
(`exp()`, `erfc()`) depend on that setting, so a value computed on a worker
thread could differ in its last few bits from the same value computed on the
calling thread. rTRNG's tests require parallel and serial random number
generation to give identical results, and failed for that reason.

With the TBB backend this was a regression in RcppParallel 6.0.0: the bundled
oneTBB copies the calling thread's floating-point settings to its workers, but
leaves out the x87 precision bits on Windows. This release patches the bundled
oneTBB so that they are carried over (reported upstream as
uxlfoundation/oneTBB#2335), and makes the tinythread backend do the same.

The TBB fix is contained in the TBB library that RcppParallel ships, so rTRNG
and other reverse dependencies do not need to be changed or rebuilt. In our
testing on Windows, the current CRAN binary of rTRNG (4.23.1-5) gives
identical parallel and serial results once this release is installed.

## R CMD check results

0 errors | 0 warnings | 0 notes

## revdepcheck results

We checked 323 reverse dependencies (293 from CRAN + 30 from Bioconductor),
comparing R CMD check results across CRAN and dev versions of this package.

 * We saw 0 new problems
 * We failed to check 12 packages

### Failed to check

* bakR                  (NA)
* bayesdfa              (NA)
* BayesPET              (NA)
* blavaan               (NA)
* ctsem                 (NA)
* demulticoder          (NA)
* expertsurv            (NA)
* GeneralizedUmatrixGPU (NA)
* multinma              (NA)
* RoBTT                 (NA)
* spsurv                (NA)
* TriDimRegression      (NA)

None of these are attributable to this release. Each failed in the same way
against the released version in the same run -- they could not be installed
or checked in the check environment. Seven of them (bayesdfa, BayesPET,
blavaan, ctsem, GeneralizedUmatrixGPU, multinma, TriDimRegression) also failed
to check when we submitted 6.2.0.
