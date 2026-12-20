#set document(title: "One Prediction After a Single Pass", date: none)
#let ink = rgb("#142840")
#let teal = rgb("#00685f")
#let muted = rgb("#50657a")
#set page(paper:"a4", margin:(x:24mm,top:24mm,bottom:24mm),
  header: context if counter(page).get().first()>1 [
    #text(size:8pt,fill:muted,tracking:0.6pt)[QUERY REPLAY  /  GAUSSIAN REGRESSION] #h(1fr) #text(size:8pt,fill:muted)[RESEARCH NOTE   1.0]
    #v(2pt)#line(length:100%,stroke:0.4pt+muted)
  ],
  footer:context [#text(size:8pt,fill:muted)[One prediction after a single pass]#h(1fr)#counter(page).display("1")])
#set text(font:"Libertinus Serif",size:12pt,fill:ink,lang:"en")
#set par(justify:true,leading:0.66em,spacing:0.82em)
#show heading.where(level:1): set text(size:18pt,fill:teal)
#show heading.where(level:2): set text(size:13pt)
#show link: set text(fill:teal)
#let boxy(body) = block(fill:rgb("#edf5f3"),inset:10pt,radius:3pt,width:100%,body)
#let E = math.bb("E")
#let P = math.bb("P")
#let R = math.bb("R")
#let ref(url, body) = link(url,body)
#let base = "https://github.com/openai/math/blob/main/"
#let origin = base+"preprints/Memory-and-precision-in-noiseless-Gaussian-regression-September-27-2026/build/sections/"
#text(size:9pt,fill:teal,tracking:1pt)[LEARNING THEORY    /    RESEARCH NOTE]
#v(8pt)
#text(size:27pt,weight:"bold")[One prediction after a single pass]
#v(5pt)
#text(size:16pt,fill:muted)[Memory limits with adaptive access to raw examples]
#v(12pt)
A new order resembles an old one. Finding its predecessor may be easy. Pricing the changes can still require learning a rule from many other orders. Suppose a learner reads the examples once, keeps a short summary, then sees just one question. It may reopen several records, choosing each address in light of the previous replies. How much must it have retained?

*Abstract.* We study an exact Gaussian linear model with a new random unit signal per context. There are $n=ceil(alpha d)$ examples, $alpha>1$. The query mixes one hidden example with independent Gaussian innovation of scale $sigma$. For a sufficiently large ratio $sigma/epsilon$, a single scalar prediction within $epsilon$ with probability $2/3$ requires and suffices to retain
$ Theta_(alpha,delta) (d^2 log_2 (sigma/epsilon)) " bits" $
whenever $1 ≤ k ≤ (1-delta)d$ raw records may be reopened, for fixed $delta>0$. With no reads, add a term of order $d log_2(1/epsilon)$. With no retained bits we compute the exact best success probability, including the two low-dimensional exceptions.

#boxy[
*Why a scalar can be hard.* A successful decoder would put many plausible signals in the same narrow interval along the query direction. We extend a list of well-separated plausible signals, keeping track of the probability that they all give this answer. Each new independent direction imposes a narrow Gaussian constraint. This leaves enough room to pay for exponentially many possible sets of reads.
]

The key external input is OpenAI's quantitative success bound for *vector recovery* in streaming Gaussian regression #link(origin+"streaming.tex")[\[1\]]. We use it after conditioning on each possible read set. The transfer to a single answer, the accounting for adaptive selection, and the dependence on the query innovation are the focus here. The learner never has to answer a second query.

*Scope.* This is a bit bound with unrestricted computation. An index lives in the summary. The archive is separate and immutable. The theorem gives no latency guarantee for attention or retrieval systems. Small synthetic tests illustrate why strong numerical controls matter. In one comparison a better quantization scheme reverses the apparent advantage of retrieval.

#pagebreak()
= 1. Experiment and results
Let $s$ be uniform on the unit sphere of $bb(R)^d$. Independently draw the rows $x_i$ of $X$ from $N(0,I_d)$ and give the learner the pairs $(x_i,y_i)$, $y_i=x_i^top s$, in order. A pass has at most $2^M$ possible states at each boundary, including the final boundary. The time index and parameters are public. Only the current state, fresh input and independent randomness can affect the next state. Computation inside a transition is free. A seed independent of all data and the query draws may be shared across stages. All maps are Borel on standard Borel spaces. We include random tapes in the seed and fix it when proving bounds. No information can pass through timing, control flow or uncharged weights.

After the pass, draw a uniform address $J in {1,...,n}$ and $z ∼ N(0,I_d)$ independently of each other and everything earlier. Reveal only
$ q = c x_J + sigma z, quad c = sqrt(1-sigma^2), quad 0 ≤ sigma ≤ 1. $
The decoder can adaptively request up to $k$ pairs by address, with unrestricted computation and temporary memory. Each request counts, including repeats. It outputs one real number $a$. Write $M_∗$ for the minimum bit budget with $P (|a-q^top s| ≤ epsilon) ≥ 2/3$. All probabilities are average case. The archive contains only the raw pairs. Even a scan of exact keys alone is extra access.

#boxy[
*Theorem 1.* Fix $alpha>1$ and $0<delta<1$. There exist $D,H,C_1,C_2>0$ depending only on these constants such that for every $d ≥ D$, $n=ceil(alpha d)$, $0<epsilon$, $sigma/epsilon ≥ H$, and integer $0 ≤ k ≤ (1-delta)d$,
$ C_1 F ≤ M_∗ ≤ C_2 F, quad
 F=d^2 log_2(sigma/epsilon) + bold(1)_(k=0) d log_2(1/epsilon). $
The two scales may depend arbitrarily on $d$. For $k ≥ d$ zero bits suffice even for exact answers.
]

A single read can therefore matter at very fine absolute precision. For instance, fix a sufficiently large ratio and take $epsilon=2^(-d^2)$. The costs are of orders $d^3$ and $d^2$ for zero reads and one read respectively. At the other extreme, for $sigma ≤ min(1/2,epsilon/2)$ one read and $O(n log n)$ bits suffice by matching and copying. Section 6 gives the entire zero-bit curve. Section 10 improves the copying range by learning a vector with logarithmically many bits per coordinate. The constants in the high-ratio result are conservative. We do not identify a universal threshold at ratio one.

We start with $sigma=1$. In this case $q=z$ is independent of the entire stream. For general $sigma>0$, grant the decoder $J$ and its record for free. It can compute $z$, and subtracting $c y_J$ and dividing by $sigma$ turns the target into $z^top s$ at tolerance $eta=epsilon/sigma$. This gift comes only after writing. Below take $eta=epsilon$ in the independent case.

#pagebreak()
= 2. From a posterior to one answer
Work on the unit sphere with chord distance. Fix a probability measure $mu$ there and a Borel answer $a(z)$ to a standard Gaussian query with law $nu$. Put
$ H_z = {s : |z^top s-a(z)| ≤ eta}, quad p(z)=mu(H_z). $
Let $B$ bound the mass of every radius-$tau$ ball centered on the sphere, $0<tau ≤ 1$. Choose an integer $m ≥ 1$ and put $K=ceil((9/tau)^m)$ and $rho=8 eta/tau$.

*Lemma 2 (one-answer transfer).* For any measurable visit set $V$ of queries, and $0<b<1/2$,
$ integral_V p(z) dif nu(z) ≤ 2b nu(V) + K B / b + rho^m / b^(m+1). $
It is essential that the first term contains the probability of visiting this branch.

*Proof.* If $K B>b$, the middle term suffices. Otherwise set $D={z:p(z) ≥ 2b}$. All sets and sections used here are measurable by integration of indicators. We prove $b^(m+1) nu(D) ≤ rho^m$.

Starting with no witnesses, select up to $m+1$ points on the sphere. The first is unrestricted. Every subsequent point must be at distance greater than $tau/4$ from the affine span of its predecessors. For any fixed prefix of length $1$ through $m$, the excluded tube has $mu$-mass at most $K B$. Indeed the projections onto this flat lie within distance one of its point nearest the origin. A maximal $tau/4$-separated set there has size at most $(1+8/tau)^m$ by packing disjoint half-radius balls in the flat. The tube on the sphere is covered by balls of radius $tau/2$ around this net. Recenter each nonempty intersection at a sphere point, doubling the radius.

Let $E$ be the part of $D$ on which all points of a fixed prefix hit the answer. If $j$ further points are needed, we claim $b^j nu(E) ≤ rho^m$. For the induction step each $z in E$ has at least $b$ mass of hits outside the excluded tube $T$ (empty at the start). Tonelli gives
$ b nu(E) ≤ integral_(s in T^c) nu({z in E:s in H_z}) dif mu(s). $
Apply the claim to each extended prefix and use $mu(T^c) ≤ 1$. No measurable choice of an optimizing answer, a prefix, or a net across different posteriors is involved.

At a full prefix $s_0,...,s_m$, simultaneous hits imply $|z^top(s_i-s_0)| ≤ 2 eta$ for $1 ≤ i ≤ m$. Gram-Schmidt in this order makes the $i$th constraint triangular in independent standard normal coordinates. The new coefficient exceeds $tau/4$. Conditional on earlier coordinates its interval has probability at most $16 eta/(tau sqrt(2 pi)) ≤ rho$. Multiplying proves the base case. Outside $D$ use $p ≤ 2b$, and on $D$ use $p ≤ 1$. This proves the lemma.

#pagebreak()
= 3. A fixed set of raw records
For now fix any set $I$ of $l<d$ rows. Put $r=d-l$, $T=n-l$ and $W_I=(X_I,y_I,U)$, where $U$ is the final state. The seed remains fixed. Let $mu_I$ be the conditional law of $s$ given $W_I$. All statements about conditional laws hold almost surely. Use a countable dense set on the sphere and define $B_I$ as the supremum of the posterior masses of its open balls of radius $2 tau$. This measurable variable dominates every closed radius-$tau$ ball mass.

*External input \[1\].* For dimension $r ≥ r_0$, $T$ independent standard Gaussian rows with exact labels of a uniform unit signal, a streaming learner with $M$ bits and unit output has probability of angular error at most $u$ bounded by
$ min {1,(2u exp(Lambda))^((r-1)/2)}, quad
 Lambda=C (1+ M/r^2) ceil(T/floor((r-1)/8)), $
for $0<u ≤ 1/10$. Here $C,r_0$ are absolute. This is the proposition #link(origin+"streaming.tex")[“Success after a bounded number of samples”], with the #link(origin+"introduction.tex")[finite-state model] of the same paper. Its strong tail, including its dependence on $M$, is needed.

*Lemma 3.* For $r ≥ max(r_0,32)$, $m=floor((r-1)/16)$,
$ E B_I ≤ L := (80 tau exp(Lambda) sqrt(2d/r))^(8m). $

*Proof.* Condition first on the fixed records alone. Their span has dimension $l$ almost surely. The known projection $s_0$ of $s$ is determined by the labels. In an orthonormal frame $Q$ of the complement write $s=s_0+R_0 Q v$. Here $R_0=sqrt(1-norm(s_0)^2)>0$ almost surely and $v$ is uniform on the unit sphere in dimension $r$, by rotational invariance. A Borel frame follows by orthogonalizing the rows and then the coordinate basis, skipping zeros.

For each fixed conditioning value we can simulate the pass with $T$ fresh examples $(g,g^top v)$ in dimension $r$. Generate the independent component $h$ in the known span and feed the row $h+Q g$ with label $h^top s_0 + R_0 g^top v$. The fixed rows at their original positions are hardwired. Fold a run of fixed rows into initialization or the preceding transition. State cardinality is unchanged. This argument uses the distribution *before* conditioning on the final state. Hardwiring only after selecting a favorable state would be invalid.

Choose the first dense center with conditional mass within any positive slack of $B_I$, a measurable function of the records and terminal state. Project it to the complement and normalize, using a fixed fallback at zero. On a hit its chord error relative to $v$ is at most $4 tau/R_0$ by the triangle inequality. Its angle is at most $2 pi tau/R_0$. Apply the external bound with $u=8 tau/R_0$ when allowed.

#pagebreak()
= 4. Paying for adaptive selection
To finish Lemma 3, use the trivial bound one when $8 tau/R_0>1/10$, and lower the exponent to $8m ≤ (r-1)/2$ after capping at one. Let the slack go to zero. It remains to bound the radius moment. The squared radius is $1$ for $l=0$ and otherwise has law $op("Beta")(r/2,l/2)$ by normalizing an independent Gaussian. Hence
$ E R_0^(-8m) = product_(i=1)^(4m) (d-2i)/(r-2i) ≤ (2d/r)^(4m). $
Averaging gives the stated bound. The estimate controls a decoder chosen from a posterior, without multiplying by the number of terminal states.

== The actual path
For $sigma=1$ pad to exactly $l=k$ distinct indices. For other positive $sigma$, fix the gifted index $J$ and pad to $l=k+1$ including it. Use the first unused indices in order after stopping, ignoring their contents. Repetition, revisiting the gift and stopping early are allowed. Let $N$ be the number of candidate sets, at most $binom(n,l) ≤ 2^n$.

For fixed $I$, run the decoder with $U,z$ and the records in $I$, filling all other records with a constant. In the correlated case reconstruct $q$ using the gift. Let $V_I$ consist of queries for which the resulting padded set is $I$. If an actual execution reads only in $I$, agreement on these rows forces identical addresses, replies, stopping decision and answer by induction. This applies in either direction whenever the padded set is $I$. Thus $V_I$ and a version of the answer there depend only on $W_I,z$. Extend that answer arbitrarily elsewhere. Given $W_I$, the independent $z$ leaves the posterior equal to $mu_I$. In particular the path imposes no further restriction on the hidden rows once $W_I,z$ are fixed. The selected rows themselves need not be independent.

Apply Lemma 2 conditionally and sum. On every common realization of the archive and state the visit events partition query space. Taking expectations and then averaging the seed and gift yields the finite bound
#boxy[$ P ("success") ≤ 2b + N ( K L/b + (8 eta/tau)^m / b^(m+1) ). quad "(1)" $]
This is where a plain union bound on prediction successes would lose the result.

== Constants
Use natural logs here. Write $x=ln(1/eta)$, $tau=exp(-x/2)$, $b=1/4$. If
$ Lambda + ln(80 sqrt(2d/r)) ≤ x/4, quad
 m (x/2-ln 64) ≥ ln N + ln 64, quad "(2)" $
then $L ≤ tau^(4m)$ and $K ≤ (16/tau)^m$. Thus (1) is at most $1/2+8N (64 tau)^m ≤ 5/8$. This calculation is valid even for shrinking residual fractions whenever the displayed conditions hold. It yields order at least $r^3 x/n$ bits when $x$ is a sufficiently large multiple of $n/r$ and $r$ exceeds the dimension cutoff.

#pagebreak()
= 5. Achievability with a finite state
To conclude the lower bound, take $r ≥ delta d/2$, $n ≤ (alpha+1)d$ and $m ≥ r/32$ for large $d$. Then $Lambda ≤ 17 C(n/r)(1+M/r^2)$. It suffices to take
$ M ≤ x r^3 /(136 C n), quad
 x ≥ 8(17 C n/r + ln(80 sqrt(2d/r))), $
and impose the second inequality of (2), which also needs only a large constant $x$ for fixed $alpha,delta$. This yields the first lower-bound term. Section 7 handles the additional zero-read cost.

*Lemma 4 (a compressed fit).* With $t=ceil(beta p)$ rows for fixed $beta>1$, a standard Gaussian design on $p$ unknown coordinates admits a least-squares fit with error at most $A_beta h$ with probability at least $0.99$, after independent unbiased rounding of entries and labels to adjacent multiples of $h$. Here $0<h<h_beta$. The same bound holds for fitting in a known affine slice of dimension $p$ containing the true unit signal in ambient dimension $d$, using $t$ independent ambient rows rounded *before* the slice is revealed. The state costs $O_beta(t d log(2/h))$ bits.

*Proof.* Write $Q$ for the orthonormal direction frame of the slice, independent of these rows and their rounding. The restricted design $X Q$ has independent standard normal entries. With probability at least $0.998$ its norm is at most $A sqrt(t)$ and its least singular value at least $a_beta sqrt(t)$. For detail, a $1/2$-net of size $5^p$ and the exponential moment $E exp(norm(g)^2/4)=2^(t/2)$ for a standard $t$-vector give the upper bound for large $A$. On that event a unit vector with image shorter than $a sqrt(t)$ gives an $a/A$-net point with image at most $2a sqrt(t)$. Gaussian density times ball volume bounds the failure probability by $(1+2A/a)^p (C' a)^t$, uniformly small for sufficiently small $a$.

Conditional on all unrounded data, the rounding matrix $D$ has independent centered entries of magnitude at most $h$. For unit $u,v$, $u^top D Q v$ has tail at most $2 exp(-w^2/(2h^2))$ at $w$, by Hoeffding since squared weights sum to one. Two $1/4$-nets of sizes at most $9^t,9^p$ cost a factor two in norm. Thus $norm(D Q) ≤ A' h sqrt(t)$ except with probability $0.002$. Choose $h_beta$ so the least singular value stays above $a_beta sqrt(t)/2$. At the true signal the expected squared residual is at most $2t h^2$ by independence and $norm(s)=1$. Markov bounds it by $1000 t h^2$ except with probability $0.002$. The least-squares objective and triangle inequality now give the claim on error, with room for overflow.

#pagebreak()
== State, identification and correlation
For the storage assertion let $D_0=t(d+1)$. The expected squared norm of all unrounded fields is $D_0$. Except with probability $0.002$ their norm is at most $sqrt(500 D_0)$. After rounding, all prefixes padded with zeros lie in a ball of radius $24 sqrt(D_0)$ for $h ≤ 1$. At every step encode the lattice point by its rank in this ball or enter a permanent overflow state. Disjoint cubes of side $h$ give at most $(C'/h)^(D_0)$ points by the volume bound for a Euclidean ball. The time index resolves the padding. Ranking may be slow. This proves Lemma 4, also for any number of rows with aspect ratio bounded above and bounded away from one.

*Matched row.* For $sigma ≤ 1/2$, keep the signs of the first $H_0=ceil(36 ln(1000 n))$ coordinates of every key. For large $d$ they fit. The matching signs differ with probability $arcsin(sigma)/pi ≤ 1/6$ by rotation in the plane #link("https://doi.org/10.1145/509907.509965")[\[2\]]. Each other row differs with probability $1/2$. Independence across coordinates and Hoeffding at threshold $1/3$ bound misidentification by $n exp(-H_0/18)$. Pairwise independence between competing rows is unnecessary. This costs $O(n log n)$ bits. With one exact read, output $c y_J+(q-c x_J)^top hat(s)$ using the identified address and a compressed fit of error at most $eta/20$. On a correct match the error is $sigma z^top (hat(s)-s)$. Bound this ideal error before charging mismatch, since conditioning on a match could bias $z$. If $sigma ≤ epsilon/2$, the same method with $hat(s)=0$ already succeeds with probability at least $P(|N(0,1)| ≤ 2)$ minus mismatch.

*Larger innovation.* For $sigma>1/2$ use $q^top hat(s)$ with a fit of error at most $a epsilon$ for small constant $a$. With high probability $norm(X) ≤ A sqrt(n)$, as in Lemma 4. For $e=hat(s)-s$, averaging over the independent index and fresh noise conditional on the pass gives
$ E_(J,z) (q^top e)^2 = c^2 norm(X e)^2/n + sigma^2 norm(e)^2. $
Choose $a$ small enough and use Markov. This handles correlation with the training rows. In both cases the combined failure probability is below $1/3$. Rounding steps are constant multiples of $eta$ or $epsilon$, so Lemma 4 at $p=d$ proves the desired upper bound with at least one read.

*Fewer stored rows near full replay.* For $sigma>1/2$ reserve $k$ fixed exact reads and use only $ceil(alpha (d-k))$ other rounded rows. The first equations define the independent affine slice of Lemma 4. This costs $O_alpha(d(d-k) log(1/eta))$. For smaller $sigma$ reserve $k-1$ fixed reads and one match, giving $O_alpha(d(d-k+1) log(1/eta)+n log n)$ bits. The fit ignores the matched read unless it is already fixed. The row counts fit since $k'+ceil(alpha (d-k')) ≤ n$ for either fixed count $k'$.

#pagebreak()
= 6. The exact zero-bit curve
*Theorem 5.* Let $M=0$ and $0 ≤ k<d$. Write $r=d-k$. Take independent $R_0^2 ∼ op("Beta")(r/2,k/2)$ (one for $k=0$) and $G ∼ chi_r$. Let $F_r(A)$ be the maximum mass of a closed interval of length $2 epsilon$ under $A$ times the first coordinate of a uniform point on the unit sphere in dimension $r$. The optimal success probability is exactly
#boxy[$ k/n E F_r(sigma R_0 G) + (1-k/n) E F_r(R_0 G). $]
For $A ≤ epsilon$ take $F_r(A)=1$. For $A>epsilon$ it is $1/2$ for $r=1$, $arccos(1-2epsilon/A)/pi$ for $r=2$, and the mass of the centered interval for $r ≥ 3$.

*Proof.* With no data-dependent state, giving extra distinct reads cannot hurt. Repeated queries can be simulated from scratch space and early stopping can be padded. Conditional on $s,q$ the indexed data are exchangeable because $J$ is uniform and hidden. After each revealed history, unused rows are still exchangeable by permutations fixing visited addresses. The next unused reply has the same conditional law whichever unused index is chosen. Induction shows that the joint law with $s,q$ is simulated by giving the first $k$ records in order and generating the requested addresses internally. The seed is independent. Thus fixed reads suffice.

Given those records, the query adds no information about $s$. Indeed it is a mixture over known rows and independent new keys, with a law determined by the known keys alone. As in Lemma 3, $s=s_0+R_0 Q v$. The unknown part of the answer has conditional law $A v_1$ where $A=R_0 norm(Q^top q)$ is observed. If $J$ was read, its key lies in the known span and the projected query has scale $sigma$. Otherwise that scale is one. Each projected standard Gaussian has length distributed as $G$ independently of the known records. This proves the mixture without revealing which component occurred.

For $r=1$ the two atoms are equally likely. For $r ≥ 2$ the coordinate density is proportional to $(1-t^2)^((r-3)/2)$ on $(-1,1)$. For $r ≥ 3$ it is symmetric and nonincreasing away from zero. For $r=2$ it increases towards either endpoint. Sliding an interval to the right from a nonnegative midpoint increases its mass until it ends at one, by comparing endpoint densities. Integrating the arcsine law gives the stated formula. All maximizing choices are measurable.

For $r ≥ 3$ each expectation with scale $a$ reduces to $P(|a R_0 Z| ≤ epsilon)$ with an independent standard normal $Z$. When $r$ grows, $R_0/sqrt(r/d)$ tends to one in probability by the chi-square representation. The independent-query transition thus occurs at tolerance of order $sqrt(r/d)$. Even at very high fixed ratios zero bits eventually suffice if $r=o(d)$ and $epsilon$ is fixed. This explains the fraction gap in Theorem 1.

*Finite-state corollary.* If the displayed optimum is $p_0$, every $M$-bit strategy succeeds with probability at most $min(1,2^M p_0)$. Fix each possible state as a constant and run that decoder without a summary. Its unconditional success is at most $p_0$, and their union covers actual success. This bound also applies to unrestricted offline summaries. It can be useful at small residual dimensions but loses the streaming cost.

#pagebreak()
= 7. No reads and fine absolute precision
*Lower bound.* With no reads, generate hypothetical questions $q_i=c x_i+sigma z_i$ for every index, with independent innovations. The questions are independent standard Gaussians independent of the signal, although the state can depend on their keys. The expected fraction answered correctly is at least $2/3$. With probability at least $1/3$ at least half are correct. This is a probability calculation for one decoder, with its seed shared across the hypothetical calls.

Fix a seed, a candidate state and a subset of $j=floor(d/4)$ indices. Ignore whether that state is attained. Conditional on the questions let $p$ be the prior mass of signals fitting all the proposed answers. For two independent prior signals $s,t$,
$ (E p)^2 ≤ E p^2 ≤ E min(1,2epsilon/norm(s-t))^j ≤ (C' epsilon)^j. $
Indeed both fitting forces every difference projection to be small. Given the signals these are independent normals of standard deviation $norm(s-t)$. For the inverse moment, $P(norm(s-t) ≤ u) ≤ (2u)^(d-1)$ for $0<u ≤ 1/2$, by integrating the spherical cap in polar angle at most $2u$ (the integral of $sin^(d-2)$ up to this angle is at most $(2u)^(d-1)/(d-1)$, and the full integral is at least $1/(d-1)$). Integrating the tail above $2^j$ gives $E norm(s-t)^(-j) ≤ 2^j (1+j/(d-1-j))$. Union over states and subsets yields
$ 1/3 ≤ 2^(M+n) (C' epsilon)^(j/2). $
This proves $Omega_alpha(d log(1/epsilon))$ for small $epsilon$, even with arbitrary offline encoding. The same argument permits all keys at decoding. Conditional on the keys and innovations the proposed answers remain independent of the two prior signals for each fixed message. Here and below, combine lower bounds by using $max(a,b) ≥ (a+b)/2$.

*Upper bound.* Only $0<sigma ≤ 1/2$ needs work. Store the coarse fit and sign index of Section 5. Store each label rounded at step $h=f epsilon$ for a small constant $f$, with a joint lattice budget as in Lemma 4 costing $O(n log(1/epsilon))$. A fine key would be expensive. Instead independently round each key at step $h$ and retain only its random bin, using independent public uniform colors for the countably many lattice points. This is random binning with side information #link("https://arxiv.org/abs/2011.12160")[\[3\]].

For the true index the fine point lies within $10 sigma sqrt(d)$ of $q/c$ except with probability below $0.03$ by Markov on $norm(z)^2$ and the rounding bound. The ball contains at most $(C' sigma/h)^d$ lattice points by the same cube argument. Use at least 100 times this many colors, rounded up to a power of two. Decode by unique color in the ball, with a fixed fallback. Conditional on the points and query the collision probability is at most $0.01$. The bins cost $O(n d log(1/eta))$ bits. The colors are independent of the archive. No stored table of data-dependent real numbers is used.

#pagebreak()
= 8. Which assumptions matter?
To complete Section 7, use the matched residual formula with the decoded fine key and rounded label. Before conditioning on decoding success, the extra key error dotted with the coarse estimate has conditional second moment at most $h^2 norm(hat(s))^2$, by independent, centered fine rounding given the data and coarse fit. Clip the estimate to the unit ball, which cannot increase its distance to the signal. The label error is at most $h$. Taking $f ≤ 1/100$ and the fit error at most $eta/20$, a union bound at thresholds $epsilon/3$ for each term, including all fit, index, overflow and bin failures, gives total failure below $1/3$. This finishes Theorem 1.

*Two further endpoints.* If $sigma ≤ min(1/2,epsilon/2)$ and reads are forbidden, the sign directory and labels alone at step $epsilon/10$ give $O(n log(n/epsilon))$ bits for $epsilon ≤ 1$. For $k=d$ the first $d$ equations are invertible almost surely. For $k=d-1$, exact recovery with probability above $2/3$ is possible with $O(d log d)$ bits, regardless of the requested precision. Use Section 5's one-dimensional slice with step $a/sqrt(d)$ and pick the nearer of the two feasible signals. Their separation is $2R_0$. Since $sqrt(d) R_0$ converges in law to the absolute value of a standard normal, take $a$ sufficiently small that $P(R_0 ≤ A_alpha a/sqrt(d))<0.1$ for large $d$. Conversely, for $sigma>0$, $r=d-k ≥ 2$ and any finite summary, exact prediction has probability zero in the independent case. For each fixed set and state, conditional on its rows alone the projected signal is nonatomic for almost every independent query. A finite union suffices. For correlated queries use the same argument conditioning also on all keys, which are independent of the signal. The innovation keeps the projected query nonzero.

*Free exact keys or offline passes.* For a fresh query, either change gives an $O_alpha(d log(1/epsilon))$ upper bound. With free keys save only rounded labels with a joint budget and fit after the stream. With offline access save a net point for the solved signal. Conversely, even granting both changes and adaptive replay, $Omega_(alpha,delta)(d log(1/epsilon))$ bits are necessary for a fresh query in the fraction regime. Condition on all keys and the fixed labels. Before the message, the residual direction is uniform as in Section 3. For any fixed center a hit of radius $2 tau$ has probability at most $min(1,(C' tau/R_0)^(r-1))$ by the cap bound. A message can choose among at most $2^M$ centers for fixed side data. Thus in (1) use $L=2^M (C' tau sqrt(2d/r))^(8m)$ by the same slack argument and moment. For $x=ln(1/epsilon)$ sufficiently large, $ln(C' sqrt(2d/r)) ≤ x/8$ and $M ln 2 ≤ m x$ give $L ≤ tau^(4m)$. This proves the lower bound. An uncharged precomputed vector field in the archive could even return the solved signal in one read.

#pagebreak()
= 9. Precision and observation noise
== Finite records
When the input to both stages is a data-independent randomized degradation applied locally to each exact record, the original learner can simulate it from the exact experiment with shared coins indexed by row. Thus the lower bound persists. This includes observing noisy labels while predicting the clean target. The query in this comparison is always generated from the original keys.

Suppose each label is transmitted through at most $B$ bits and the remaining transmitted fields depend only on keys and independent randomness. Even with every encoded row available, $n B = Omega_alpha(d log(1/epsilon))$ for small $epsilon$. Concatenate all label fields as one message and apply Section 7 with free keys. Conversely, independent stochastic rounding of all entries and labels at step $a epsilon$, with clipping range $C' sqrt(log(n d))$, suffices with full access for small $a$ and large $C'$. A Gaussian tail union bound charges clipping, and Lemma 4 with the conditional query calculation bounds the rest. This uses $O(log(1/epsilon)+log log(n d))$ bits per field. It is a sufficient format. It need not be optimal for every individual field.

== Gaussian noise
*Proposition 6.* If the observed labels are $X s + xi g$, with independent standard Gaussian $g$ and $xi>0$, even an offline learner seeing all records has success at most
$ C_alpha epsilon / min(xi,1) + o_d(1) $
uniformly in $sigma,xi,epsilon$. For $xi ≤ c_alpha epsilon$ and small $epsilon$, ordinary least squares on all records suffices. In the high-ratio regime the same memory orders as in Theorem 1 suffice for such small noise.

*Proof.* On $norm(X) ≤ A sqrt(n)$, grant the more informative observation $w=s+lambda g'$ for an independent standard $d$-vector $g'$ and $lambda=xi/(A sqrt(n))$. Given $X$, add independent centered normal noise with covariance $xi^2 I_n-lambda^2 X X^top$ to $X w$ to simulate the labels. Discard the exceptional design event, with probability tending to zero. For the upper bound on genie success we can drop the restriction to good designs.

Also reveal the projection of $s$ along $w$. The remaining direction is uniform by rotation around $w$, independently of $X,q$ given the genie. Its radius is $lambda norm(g'_perp)/norm(w)$, where the perpendicular component here is relative to $s$. With probability tending to one, $norm(g'_perp) ≥ sqrt(d)/2$ and $norm(g') ≤ 2 sqrt(d)$. The radius is therefore at least a constant depending only on $alpha$ times $min(xi,1)$. The query is marginally standard normal and independent of the genie. Its length projected perpendicular to $w$ exceeds $sqrt(d)/2$ with high probability. The unit-sphere coordinate density in dimension $d-1$ is bounded by $C' sqrt(d)$ by integrating on $[-1/sqrt(d),1/sqrt(d)]$. The interval bound follows. These high-probability tests may be stated in terms of the revealed radius and projected length.

For sufficiency in Proposition 6, the least-squares residual at the truth has norm at most $2 xi sqrt(n)$ with high probability. The argument of Lemma 4 adds this term to the rounding residual. In the small-innovation branch charge the noise in the true matched label separately before conditioning on identification. For the no-read bins, round the observed label instead of the clean one. The joint lattice budget increases by only a constant factor. Choosing $c_alpha$ and the step constants small enough proves the claim.


#pagebreak()
= 10. An intermediate precision regime
The high-ratio condition is substantial. A streaming vector can move the useful range of one matched read well beyond copying. The update below is the classical #link("https://arxiv.org/abs/math/0702226")[Kaczmarz projection] on a fresh equation.

*Proposition 7.* Suppose $k ≥ 1$, $k/d → kappa < 1$, $n=ceil(alpha d)$, and $sigma>0$. Write $t_0=Phi^(-1)(5/6)$ for the positive standard normal quantile, and
$ L_0=sqrt((1-kappa) exp(-alpha+kappa)). $
If $liminf_(d → infinity) epsilon/sigma > t_0 L_0$, then $O(d log d)$ bits suffice for all sufficiently large $d$. The constant can depend on the strict slack. This is a sufficient condition only.

*Proof.* Reserve the first $h=k-1$ records for exact reading. Start with zero. On each other row replace the current $v$ by
$ v + x_i (y_i-x_i^top v)/norm(x_i)^2. $
After the pass project onto the affine space of the reserved equations. Ignore any other reads when forming this estimate. For the unrounded recursion the squared error after each new equation is multiplied by $1-B$, where $B$ is the squared projection of the current unit error direction onto a fresh random unit row. Conditional on all preceding updates its law is $op("Beta")(1/2,(d-1)/2)$, independent of the past. Its first two moments are $1/d$ and $3/(d(d+2))$. The mean product is $(1-1/d)^(n-h)$ and the second moment divided by the squared mean is
$ (1+2/((d-1)(d+2)))^(n-h) → 1. $
Projection using the independent reserved rows retains a fraction $op("Beta")((d-h)/2,h/2)$ of squared error (one if $h=0$), concentrating at $1-kappa$. Thus the final error norm tends in probability to $L_0$. Round each updated coordinate to the nearest multiple of $d^(-2)$ within $[-3,3]$. Nonexpansiveness bounds the accumulated perturbation by $n sqrt(d)/(2d^2)=o(1)$. The exact iterates have norm at most two, so this range suffices. The fit uses $O(d log d)$ bits.

For $c ≥ c_0>0$ use the remaining read to match, now with $O(c_0^(-2) log n)$ sign bits per row. The disagreement gap from $1/2$ is $arcsin(c)/pi ≥ c_0/pi$, so a midpoint test has vanishing error. The ideal residual divided by $sigma$ is a fresh normal times the error norm. The strict slack gives success above $2/3$ by a fixed margin. For $c<c_0$ omit matching. In the scaled error the extra term is $(c/sigma)x_J^top (hat(s)-s)$. Its conditional second moment on the good design and bounded error event is $O(c_0^2)$ for $c_0≤1/2$, by Section 5. Take $c_0$ small enough and use the slack with Markov. This covers varying innovation scales.

At $alpha=2$, $sigma=0.02$, $d=256$, ratio three and 1,000 contexts, one read gave 606 hits and 129 reads gave 691. The respective limits for these constructions are 63.5% and 68.2%. All addresses matched. See #raw("online.py") for the full grid.

#pagebreak()
= 11. Numerical checks
== Did retrieval solve the prediction task?
All experiments are synthetic. A query is scored once per context and method, with absolute tolerance $0.01$ unless stated otherwise. Only the mathematical model has real-valued exact reads. The experiments use floating point. Counts and reproductions are in the accompanying scripts.

#image("contrast.pdf",width:100%)
#text(size:9pt,fill:muted)[*Figure 1.* Left, matching and prediction on 4,096 paired contexts per ratio. Right, independent questions at a common bit ceiling, averaging the two seed medians from the follow-up experiment. Smaller errors are better.]

At $d=64,n=128$ the first 28 sign bits of each key found the correct address in all four nearly repeated conditions. Copying the scaled label succeeded 3,905, 2,807, 1,558 and 787 times, respectively. Perfect address information gives exactly the same counts. The reference probability is $P(|Z| ≤ epsilon/sigma)$, so this test only diagnoses copying. In an independent simulation at $d=12,n=24,epsilon=0.12$, the exact zero-bit formula gave 0.459 for independent questions and ten reads (Monte Carlo evaluation). Fixed and adaptive policies using the optimal endpoint interval gave 0.455 and 0.472 over 6,000 contexts. In this two-dimensional residual the density rises near the endpoints.

In a separate fresh-query pilot a table with 3-bit coordinates and 11-bit labels cost 25,984 bits. With $U$ the rounded design, rank rows by the absolute entries of $U (U^top U)^(-1) q$. Constrain the coarse least-squares solution by 16 original rows, using its Gram metric. Median absolute errors were 0.07961 and 0.08504 for two seeds. Random rows gave 0.12677 and 0.11932. Centered statistics without replay gave 0.02600 and 0.02420. All use the same ceiling.

In two new runs of 512 contexts each, 12-bit upper-triangular Gram and cross-product counters used 25,728 bits. Quantize increments at every row. The wide range is $± 4n$ and the tight range $± 8 sqrt(n)$ with saturation. Subtracting the identity increment alone left wide-range medians near 0.15. Tightening everything without centering clipped in every context. Keeping only the diagonal wide reached 0.02987 and 0.02941. Centering and tightening together reached 0.02447 and 0.02442, improving to 0.01957 and 0.02020 with 16 random constraints in the estimated Gram metric. Full least squares and $d$ raw reads had errors near machine precision. No universal advantage for influence ranking follows.

#pagebreak()
= 12. A learned readout under controls
Each context draws a new rule. At $d=12,n=24$ compare 360 bytes of packed float32 sufficient statistics against 360 bytes of rounded rows (12 signed bytes, a scale byte and a two-byte label per record). Both feed eight steps $h_(i+1)=h_i+u_i (r-G h_i)$ from zero. Here $G,r$ are empirical Gram and cross-product means divided by the mean Gram diagonal, floored at 0.01 for the divisor. Learn the eight scalars by Adam from true scalar targets, without access to the teacher vector, true address or a solver. Each of four variants receives the same 400 batches of 96, learning rate 0.012 and three training seeds.

The hybrid scans the rounded table to minimize $norm(q-c x_i)$ with rounded keys. It uses one 52-byte float32 record and the residual formula of Section 5. The closest control uses its own rounded record in that same formula. Both use the supplied scale. Matching, normalization and the formula are built in. A separate comparison freezes the hybrid weights and changes only the read. Direct least-squares solvers are external controls.

#align(center)[#table(columns:(1fr,56pt,52pt,52pt),align:(left,right,right,right),inset:5pt,stroke:none,
  table.hline(stroke:0.6pt+ink), [*Success (%)*],[$sigma=0.02$],[$0.2$],[$1$],table.hline(),
  [Statistics, learned steps],[21.7],[19.1],[11.3],
  [Table, learned steps],[17.3],[16.7],[8.8],
  [Table with rounded correction],[93.8],[39.3],[10.2],
  [Table with one raw read],[99.2],[41.5],[10.2],
  [Copy after matching],[38.6],[4.0],[0.6],
  [Table alone, least squares],[99.5],[99.0],[95.2],
  [Full least squares],[100],[100],[100],table.hline(stroke:0.6pt+ink))]
#text(size:9pt,fill:muted)[*Table 1.* Fresh Gaussian rules, 1,024 contexts per scale and training seed. Means rounded to one decimal. Per-seed ranges and errors appear in the release.]

At scale 0.02 the frozen-weight rounded control reached 93.8%. Sparse rules combining two groups absent together in the sparse training component gave 98.9% for the hybrid. Consistently permuting field identities changed predictions by at most $3 times 10^(-5)$ across the sparse tests. A separate test with 3,072 sparse pricing rules gave 3,045 hits both before and after replacing and sorting the field names. These tests check numerical permutation behavior, with no language parsing. Replacing coordinate standard deviations by a linear ramp from 0.2 to 2 reduced hybrid success to 47.5% despite perfect address matching. Adding independent unit noise to 10% of labels in expectation gave 81.8%. Doubling context length gave 100% but doubled table storage. 

The 24-row raw archive costs 1,248 bytes. The rounded and raw correction paths share the same matrix products, scan and eight updates. Batch-one CPU median times including encoding were about 797 and 768 microseconds in one run. Direct table least squares took 247 and full least squares 87. These Python timings mix implementation costs. They do not support an end-to-end speedup. There is no evidence here about trained language models.

#pagebreak()
= 13. Relation to prior work
*Streaming.* The quantitative vector theorem #link(origin+"streaming.tex")[\[1\]] does the hard work of limiting localization during writing. Its output cannot reread discarded observations. Neither recovery of the vector nor high performance on multiple actual queries is part of our success condition. #link("https://proceedings.mlr.press/v99/dagan19b.html")[Dagan, Kur and Shamir] treat streaming linear prediction tasks including regression with a residual objective. #link("https://arxiv.org/abs/1904.08544")[Sharan, Sidford and Valiant] analyze memory and sample tradeoffs for small estimation error. #link("https://proceedings.mlr.press/v291/li25d.html")[Li and coauthors] treat multiple passes in learning. Ordered extra passes and a small number of random accesses after a fresh query impose different restrictions.

*Data structures.* #link("https://doi.org/10.4230/LIPIcs.CCC.2026.41")[Garg et al., CCC 2026, Theorem 1 and Lemma 8] lift remaining min-entropy under partial assignments to lower bounds on systematic data structures. The general lemma pays for an arbitrary sketch via entropy of the output. A single approximate scalar does not supply that much output entropy. Unrestricted offline sketches in fact beat the quadratic bound for fresh queries. The exponential budget here comes from the streaming restriction plus multiple *posterior witnesses for the same answer*. Our finite-scale argument uses ordinary covering, Gaussian anti-concentration and conditioning. We claim no new general projection theorem.

*In-context learning and architectures.* #link("https://arxiv.org/html/2608.14528v1")[Kato and Kato, Theorem 5.1] give a sufficient handover for Gaussian regression. Their writer can use the history at the boundary and must include retained examples in the record. #link("https://arxiv.org/html/2607.03660v1#S4")[Letey et al., Section 4] already isolate improvements due to correlated queries. #link("https://arxiv.org/html/2506.03100v3")[Guo et al.] study retrieval noise and prediction risk for in-context learning. #link("https://arxiv.org/abs/2610.25250")[MuRA] studies dependent retrieval through function composition. #link("https://proceedings.mlr.press/v306/tumma26a.html")[Preconditioned DeltaNet] and #link("https://proceedings.mlr.press/v306/park26f.html")[Q-Delta] study richer recurrent updates. Contextualized records, free scans and query-aware writing can change the problem. Our bounded raw interface deliberately separates these mechanisms.

*Other references.* \[1\] OpenAI, #link(origin+"introduction.tex")[Memory and precision in noiseless Gaussian regression], September 27, 2026. \[2\] M. Charikar, #link("https://doi.org/10.1145/509907.509965")[Similarity Estimation Techniques from Rounding Algorithms], STOC 2002. \[3\] For related side-information coding see #link("https://arxiv.org/abs/2011.12160")[Wyner-Ziv Estimators], especially the use of quantization with correlated side information.

*Limitations and verification.* The positive-memory tradeoff near full replay and the intermediate-ratio optimum remain open here. The results concern isotropic linear examples, an ideal archive and one query. Selected measure inequalities, triangular steps and deterministic access arguments have Lean 4 checks. The full Gaussian theorems remain paper proofs. The release specifies all formal hypotheses and the unrerun external input. OpenAI Codex assisted with derivations, implementation, verification and writing. This manuscript has not undergone external peer review.
