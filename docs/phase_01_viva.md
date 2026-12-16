# NogorSheba · Phase 01 viva

Use synthetic coordinates in the test suite to demonstrate the calculations. No server data is needed.

## Spatial reasoning

1. **What question does the module answer?** It identifies groups of nearby active reports, estimates priorities and preserves selectable individual hazards.

2. **Why DBSCAN?** It can find irregular, connected groups without requiring a predetermined number of clusters. It also explicitly identifies isolated observations.

3. **How does it differ from K-means?** K-means minimizes squared distance to a fixed number of centroids and typically assigns every sample. DBSCAN uses local neighborhood counts and connectivity. A curved road can form one cluster even when its ends are far apart.

4. **What does ε mean?** It is the maximum inclusive distance between two neighbors. Here the initial radius is 50 metres. বাংলা ব্যাখ্যা — নির্দিষ্ট বিন্দুর কতটা দূর পর্যন্ত প্রতিবেশী খোঁজা হবে।

5. **What does MinPts mean?** At least three observations, including the candidate, must lie in its neighborhood by default. নিজের বিন্দুটিও গণনায় ধরা হয়।

6. **What is a core point?** A point meeting MinPts. It can expand the group's search into its own neighborhood.

7. **What is a border point?** A non-core point directly reachable from a core point. Its own neighbors do not extend the cluster.

8. **Does noise mean unimportant?** No. It means no core point reaches that report. গুচ্ছের বাইরে থাকা বিপদও গুরুত্বপূর্ণ। The report remains visible by default.

9. **How can noise become border?** The initial seed can have fewer than MinPts. A later core may reach it. We distinguish visited from assigned and compute the final noise list only after expansion.

10. **Why Haversine?** Latitude and longitude are angular coordinates. Great-circle distance gives a consistent approximate surface distance in metres. Longitude degrees become shorter near the poles.

11. **How does the index avoid missing near neighbors?** A Euclidean chord through the Earth is at most the surface distance. For a qualifying point, the difference along each Cartesian axis fits within one grid width. Searching a 3 × 3 × 3 neighborhood covers all candidates.

12. **Can DBSCAN put two points 150 m apart in the same 50 m cluster?** Yes. A chain of core points can bridge them. Epsilon limits each step.

13. **How do you handle identical locations?** Separate report IDs still count. Multiple copies of one ID produce one analysis record after validation. The original store is untouched.

14. **How do you assign an ambiguous border?** The first expanding core group in deterministic ID order claims it. Reordering the input does not alter that decision.

15. **What does the circle mean?** Its center uses the spherical mean and its radius is the maximum member distance from that center. The circle is an approximation and may cover unrelated streets.

## Interpreting the score

16. **Is the risk formula learned?** No. It is a transparent engineering heuristic. It has no calibrated crash probability interpretation.

17. **What are the four weights?** Up to 50 points for rated mean severity, 25 for rated maximum, 20 for nearby concentration and five for additional evidence.

18. **Why include the maximum?** One severity-five report deserves attention even among minor reports. It also gets an independent warning and its own individual score.

19. **How is spatial concentration normalized?** For each member count up to five other members inside 50 m, divide by five, then average those fractions. This reference distance stays fixed during epsilon changes.

20. **Why remove one confirmation per report?** The starting count already includes the initial submission. Add nonnegative witness entries after subtracting that baseline. Counts across reports can involve the same person.

21. **Can confirmations dominate the result?** Ten additional entries reach the five-point cap. Another hundred cannot increase this term further.

22. **What is the score for one severity-five hazard with no extra evidence?** The mean and peak each equal five, yielding 50 + 25 = 75. Its category is critical even if isolated.

23. **How is zero treated?** It means unrated. A group with no ratings receives no score. শূন্য মানে মাত্রা নির্ধারণ করা হয়নি। Mixed groups report the missing count.

24. **Do type and age increase risk?** They describe context only. Unresolved hazards retain their risk over time. Future observations are capped at analysis time and flagged.

25. **Demonstrate a calculation.** Three mutually close reports with ratings 3, 4 and 5 and four additional entries yield 40 + 25 + 8 + 2 = 75.

26. **Can high density coexist with low severity?** Yes. Six adjacent severity-one reports with baseline confirmations give 10 + 5 + 20 = 35. Density can be saturated while the risk remains moderate.

## Implementation and evaluation

27. **How is the heatmap made?** Each projected report adds a compact radial kernel to nearby grid vertices. The sum controls opacity and color. Triangles interpolate the field.

28. **Why does the heatmap change with zoom?** The display bandwidth follows the projected 50 m radius with limits for readability. The overlay depicts local concentration at the current scale. It is unsuitable as a fixed square-kilometre rate.

29. **Which filter runs first?** Eligibility precedes everything. Type and severity select samples before clustering. Risk selection happens only after scoring. It keeps whole matching zones and matching isolated reports.

30. **How expensive is clustering?** Sorting takes O(n log n). Index creation is linear. Searching costs the number of nearby candidates, potentially O(n²) in a dense cell.

31. **What is the memory cost?** Linear for points, bins, visited IDs, queues and results. Only one working neighborhood is needed at each expansion step. The heatmap adds a viewport-sized grid.

32. **Why debounce adjustments?** Slider movement can emit many intermediate values. A 240 ms quiet period reduces repeated work. A revision check discards obsolete completions.

33. **How does offline use work?** The module reads the in-memory store populated from existing local persistence. Lists, scores and filters remain available without tile downloads.

34. **What happens after synchronization?** The existing store notifies listeners. Changes to eligible observation fields invalidate derived results. GIS adds no synchronization queue or server query.

35. **What protects officer boundaries?** The current session must match the opening user, officer role and authority. Only locally accepted active reports in that authority are eligible. A changed session invalidates the controller.

36. **What would you validate next?** Test several cities and phone sizes, measure GPS uncertainty and compare priorities against independently reviewed outcomes. Assess reporting bias before treating any pattern as representative.

37. **What limits the model?** Straight-line proximity can connect parallel streets. Reporting activity varies by area. Cached data can be stale, and severity ratings may be missing. An empty map gives no assurance of road safety.
