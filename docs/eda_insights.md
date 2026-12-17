Insights for docs/eda_insights.md
Growth came from order volume, not basket size. Monthly sales grew from about 112K (Jan 2017) to about 988K (Nov 2017), while the average order value stayed in a narrow 124 to 149 band.

Nov 2017 is the peak (987,765, +52% on the month), followed by -26.5% in Dec. Treat it as a hypothesis that it is a promotional or Black Friday effect, and check the daily data below. Do not state it as fact.

2018 is a plateau, then softening. Sales ran at 830K to 980K through May, then fell about 14% between May (977,545) and Aug (838,577).
Early growth percentages are inflated by the tiny base (Jan to Mar 2017). Quote growth rates from mid-2017 onwards.

Order values are heavily right-skewed. The median order is 86.50 against a mean of 137.00, the skewness is 9.9, and the maximum is 13,440. Use medians alongside means, and don't remove the outliers, because your plan says to investigate them first.

Concentration: the top 5 categories make up about 40% of sales, and SP, RJ and MG together make up about 63%. SP alone makes up about 38%.
Repeat customers are only 3.0% of 93,104 unique customers (180 customers ordered 3 times, 28 ordered 4 times and 9 ordered 5 times). Most customers buy once, which affects how you define churn.

Price and freight are moderately correlated (0.41).

Add to docs/eda_insights.md (customer findings from cells 2 and 3) form  08 note book
93,104 customers. The biggest segments are Inactive (24.1%), New (23.2%) and Mid (19.4%). Repeat buyers (Loyal and Repeat-lapsing) total 2,789, or 3.0%.
At-risk high-value is a real opportunity. It has 13,708 customers (14.7%) averaging 276.6 in spend and about 394 days since their last order. These are an analytical re-engagement target. It is not verified that a campaign would bring them back.
Inactivity risk (assumed thresholds of 90 and 180 days): 59.4% High, 21.0% Medium and 19.6% Low. The median recency is 220 days. Since 97% of customers bought only once, "High risk" mostly means they did not buy again, which is not confirmed churn.