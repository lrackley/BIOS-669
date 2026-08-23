DM "log; clear; ";

*********************************************************************
*  Assignment:    ADSC	                                     
*                                                                    
*  Description:   Create figures for respiratory study
*
*  Name:          Lauren Rackley
*
*  Date:          3.11.2021                        
*------------------------------------------------------------------- 
*  Job name:     ADSC_graphs_lrackley.sas
*
*  Purpose:      Make figures for RESP study
*                                         
*  Language:      SAS, VERSION 9.4  
*
*  Input:       resp.for_analysis
*
*  Output:      PDF output
*                                                                    
********************************************************************;
*must run adsc_lrackley.sas first to create resp.for_analysis dataset;
%LET job=ADSC_graphs;
%LET onyen=lrackley;
%LET outdir=c:\bios 669\assignments;

OPTIONS NODATE MPRINT MERGENOBY=WARN VARINITCHK=WARN ;
ODS _ALL_ CLOSE;
footnote "Job &job._&onyen run on &sysdate at &systime";

libname resp "C:\BIOS 669\Resp";

ods pdf file="&outdir\&job._&onyen..pdf" style=journal;

/*Create all necessary formats at the start of the program*/
proc format;
	value $gendf
		'M'='Males'
		'F'='Females'
	;

	value visf
		1="Baseline"
		2="Follow-up Year 1"
		3="2"
		4="3"
		5="4"
		6="5"
	;
	
	value $goldf
		'Stage I, Mild' = 'Mild'
		'Stage II, Moderate'='Moderate'
		'Stage III, Severe'='Severe'
		'Stage IV, Very Severe' = 'Very Severe'
		'At Risk'='At Risk'
		;

run;

/*Create the first graph*/
title1 "Graph 1: BMI of Study Participants by Gender and Visit";
proc sgpanel data=resp.for_analysis ;
	format gender $gendf. visit visf.;
	panelby gender/ novarname;
	vbox BMI / category=visit;
	rowaxis label="BMI";
	colaxis display=(nolabel);
run;
title1;

/*Only select patients with 4 or more visits*/
data visits;
	set resp.for_analysis;
	by fakeid visit;
	if last.fakeid and visit ge 4 then output;
	keep fakeid;
run;

proc sql;
	create table only4visits as select r.fakeid, r.gender, r.visit, r.BMI, r.GOLD
		from visits v
		left join
		resp.for_analysis r 
		on v.fakeid=r.fakeid
		and visit in (1,2,3,4);
quit;

title1 "Check to see if same number of subjects for each visit";
proc freq data=only4visits;
	tables gender*visit/norow nocol nopercent;
run;
title1;

/*Create variables for Graph 1A header*/
proc sql noprint;
	select count(distinct fakeid) into: fems trimmed
		from only4visits 
		where gender='F';

	select count(distinct fakeid) into: males trimmed
		from only4visits
		where gender='M';
quit;

%put &=fems &=males;

proc format;
	value $gen1a
		'M'="Males (N=&males)"
		'F'="Females (N=&fems)"
		;
run;
*Create graph 1A;
title1 "Graph 1A: BMI of Study Participants by Gender and Visit";
title2 "Only Participants through Visit 4 Who Completed All Four Visits";
proc sgpanel data=only4visits ;
	format gender $gen1a. visit visf.;
	panelby gender/ novarname;
	vbox BMI / category=visit;
	rowaxis label="BMI";
	colaxis display=(nolabel);
run;

title1;
title2;

proc sql number;
	create table graph2 as select avg(bmi) as mean, count(BMI) as N, baseGOLD, visit
		from resp.for_analysis
		group by baseGOLD, visit
		having calculated N gt 2;
quit;

ods graphics / maxlegendarea=50 height=7.5in;
*added axis table to show N at each visit;
title1 "Graph 2: Mean BMI Over Time by Baseline GOLD Status";
title2 "Table with Participant Counts";
proc sgplot data=graph2;
	format visit visf. baseGOLD $goldf.;
	series  x=visit y=Mean / group=baseGOLD markers;
	xaxistable N / class=baseGOLD colorgroup=baseGOLD
               title="Number of Participants" location=outside;
	yaxis label="Mean BMI";
	xaxis display=(nolabel);
	footnote2 "Omitting Groups Where N < 3";
run;
title1;
title2;

*output dataset for graph 2A;
proc sql;
	create table graph2a as select count(BMI) as N, avg(BMI) as mean, GOLD,
	visit
		from resp.for_analysis
		group by GOLD, visit
		having calculated N gt 2;
quit;

ods graphics/ maxlegendarea=40 height=7.5in;
title1 "Graph 2A: Mean BMI Over Time by GOLD Status";
title2 "Table with Participant Counts";
proc sgplot data=graph2a;
	format visit visf. GOLD $goldf.;
	series  x=visit y=Mean / group=GOLD markers;
	xaxistable N / class=GOLD colorgroup=GOLD
               title="Number of Participants" location=outside ;
	yaxis label="Mean BMI";
	xaxis display=(nolabel);
run;
title1;
title2;
footnote2 "Omitting Groups Where N < 3";


*output dataset for graph2b from only4visits dataset;
proc sql number;
	create table graph2b as select count(BMI) as N, avg(BMI) as mean,
	GOLD, visit
		from only4visits
		group by GOLD, visit
		having calculated N gt 2;
quit;

ods graphics/ maxlegendarea=40 height=7.5in;
title1 "Graph 2B: Mean BMI Over Time by GOLD Status";
Title2 "Only Participants Through Visit 4 Who Completed All Four Visits";
title3 "Table with Participant Counts";
proc sgplot data=graph2b;
	format visit visf. GOLD $goldf.;
	series  x=visit y=Mean / group=GOLD markers;
	xaxistable N / class=GOLD colorgroup=GOLD
               title="Number of Participants" location=outside;
	yaxis label="Mean BMI";
	xaxis display=(nolabel) values=(1 to 4 by 1);
run;
title1;
title2;
title3;
footnote2 "Omitting Groups Where N < 3";


/*proc datasets library=work kill nolist;*/
/*quit;*/

ods pdf close;
DM 'log; file "&outdir\&job._&onyen..log" replace';

