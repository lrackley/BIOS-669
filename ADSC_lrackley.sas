DM "log; clear; ";

*********************************************************************
*  Assignment:   ADSC                                         
*                                                                    
*  Description:  Create analysis dataset for respiratory data
*
*  Name:         Lauren Rackley
*
*  Date:         March 10, 2021                              
*------------------------------------------------------------------- 
*  Job name:      ADSC_lrackley.sas
*
*  Purpose:       Derive GOLD and BMI variables
*                                         
*  Language:      SAS, VERSION 9.4  
*
*  Input:         dem2018, cln2018, cdf2018, fup2018
*
*  Output:        resp.for_analysis
*                                                                    
********************************************************************;
%LET job=ADSC;
%LET onyen=lrackley;
%LET outdir=c:\bios 669\assignments;

OPTIONS NODATE MPRINT MERGENOBY=WARN VARINITCHK=WARN ;
ODS _ALL_ CLOSE;
FOOTNOTE "Job &job._&onyen run on &sysdate at &systime";

libname resp "C:\BIOS 669\Resp";

ODS PDF FILE="&outdir\&job._&onyen..PDF" STYLE=JOURNAL;
*sort CDF by fakeid visit fseqno before using last.visit;
proc sort data=resp.cdf2018;
	by fakeid visit fseqno;
run;

/*proc freq data=resp.cdf2018;	*/
/*	tables fseqno;*/
/*run;*/

*only keep last record per subject where cdfa2 in FPD;
data cdf;
	set resp.cdf2018;
	by fakeid visit fseqno;
	if last.visit and cdfa2 in ('F','P','D');
run;
/**/
/*Project manager recommended these changes*/
data dem;
	set resp.dem2018;
	if fakeid='1575' then dema6b='K';
	if fakeid='0524' then dema6b='P';
	if fakeid='0260' then dema6d='I';
	if fakeid='0804' then dema6d='C';
run;

*get master list of IDs from joining cdf to dem2018;
proc sql;
	create table population as select d.*
		from dem d
		inner join cdf c
		on d.fakeid=c.fakeid;
quit;

*rename and keep only necessary variables from CLN;
data CLN(rename=(CLNB1D=FVC CLNB1E=FEV1 CLNB1D1=FVCpct CLNB1E1=FEV1pct));
	set resp.cln2018;
	keep CLNB1D CLNB1E fakeid visit CLNB1D1 CLNB1E1;
run;

/*Project manager recommended these changes*/
data FUP;
	set resp.fup2018(rename=(fupa4d=FVC fupa4d1=FVCpct fupa4e=FEV1 fupa4e1=FEV1pct));
	if fakeid='0467' and visit=2 then fupa3b='P';
	if fakeid='0648' and visit=3 then fupa3b='K';
	if fakeid='0799' and visit=2 then fupa3b='P';
	if fakeid='1194' and visit=6 then fupa3b='P';
	if fakeid='1742' and visit=2 then fupa3b='K';
	if fakeid='1779' and visit=2 then fupa3b='P';
	keep fakeid visit fupa3b fupa3a FVC FVCpct FEV1 FEV1pct;
run;

*sort population and CLN before merging;
proc sort data=population;
	by fakeid;
run;

proc sort data=CLN;
	by fakeid;
run;

*merge population with CLN;
data pop_CLN;
	merge population(in=a) CLN;
	by fakeid;
	if a;
run;

*sort FUP to merge with population;
proc sort data=FUP;
	by fakeid;
run;

data pop_FUP;
	merge population(in=a keep=fakeid) FUP(in=b);
	by fakeid;
	if a and b;
run;

*stack pop_CLN with pop_FUP;
data everyone;	
	set pop_CLN pop_FUP;
	keep fakeid visit fseqno dema2 dema6a dema6b dema6c dema6d FVC FVCpct FEV1 FEV1pct
	fupa3b fupa3a;
run;

*check which visits are in the dataset - should be visit = 1 up to visit=6;
title1 "See which visits are in dataset";
proc freq data=everyone;
	tables visit / missing;
run;
title1;

*sort by fakeid so you can use set by retain;
proc sort data=everyone;
	by fakeid;
run;

*BMI derivation;
data BMI;
	set everyone;
	by fakeid;
	retain height_m;
	*set height missing for first occurrence of fakeid in the dataset;
	*need height value for every subject;
/*	convert all heights to meters*/
	if first.fakeid then do;
		height_m=.;
		end;
	if dema6d='C' then height_m=dema6c/100;
	if dema6d='I' then height_m=dema6c*0.0254;
/*	Calculate BMI with visit 1 data*/
	if visit=1 then do;
	if dema6b='K' then weight_kg=dema6a;
	else if dema6b='P' then weight_kg=dema6a/2.2;
	BMI=weight_kg/(height_m**2);
		end;
/*	Calculate BMI for follow-up visits*/
	if visit gt 1 then do;
	if fupa3b='K' then weight_kg=fupa3a;
	else if fupa3b='P' then weight_kg=fupa3a/2.2;
	BMI=weight_kg/(height_m**2);
	end;
run;

data GOLD;
	set BMI;
	length GOLD $ 500;
	ratio=FEV1/FVC;
	if  .z < FEV1/FVC < 0.70 and FEV1pct ge 80 then GOLD='Stage I, Mild';
	else if .z<FEV1/FVC < 0.70 and 50 le FEV1pct lt 80 then GOLD='Stage II, Moderate';
	else if .z<FEV1/FVC < 0.70 and 30 le FEV1pct lt 50 then GOLD='Stage III, Severe';
	else if .z < FEV1/FVC < 0.70 and .z < FEV1pct lt 30 then GOLD='Stage IV, Very Severe';
	else GOLD='At Risk';
run;

proc sort data=GOLD;
	by fakeid visit;
run;

data baseGOLD;
	set GOLD;
	by fakeid visit;
	retain baseGOLD;
	if first.fakeid then baseGOLD=GOLD;
run;

*sort and merge all these to get final dataset;
proc sort data=baseGOLD;
	by fakeid;
run;

*bring in gender for all records;
proc sort data=population(keep=fakeid dema2 rename=(dema2=gender)) out=demgender;
	by fakeid;
run;

data for_analysis;
	merge baseGOLD(in=a) demgender(in=b);
	by fakeid;
	if a and b;
	drop dema2 ;
run;

*sort the final dataset by key variables;
proc sort data=for_analysis out=for_analysis_sorted;
	by fakeid visit fseqno;
run;

data resp.for_analysis;
	set for_analysis_sorted;
	label baseGOLD = 'Baseline GOLD Status'
	GOLD='Visit-Specific GOLD Status'
	BMI='BMI'
	gender='Gender'
	height_m='Height (meters)'
	weight_kg='Weight (kg)'
	ratio='FEV1/FVC Ratio';
run;


title "Contents of Final Dataset";
proc contents data=resp.for_analysis;
run;

title;

title "Print first 10 records";
proc print data=resp.for_analysis (obs=10) label;
run;

title;

title "Check BMI - visit 1";
proc print data=resp.for_analysis(obs=20);
	where visit=1;
	var fakeid visit dema6a dema6b weight_kg dema6c dema6d height_m BMI;
run;
title;

title "Check BMI - followup";
proc print data=resp.for_analysis(obs=20);
	where visit gt 1;
	var fakeid visit fupa3a fupa3b weight_kg dema6d height_m BMI;
run;
title;

title "Check baseGOLD for visit=1";
proc means data=resp.for_analysis n nmiss min max;
	where visit=1;
	class basegold / missing;
	var ratio FEV1pct;
run;
title;

title 'One-way frequencies of gender, visit, baseGOLD, and GOLD';
proc freq data=resp.for_analysis;
	tables gender visit baseGOLD GOLD;
run;
title;

title 'Crosstabs of GOLD and visit';
proc freq data=resp.for_analysis;
	tables GOLD*visit/list missing;
run;
title;

title 'Descriptive Statistics for BMI';
proc means data=resp.for_analysis n nmiss min max;
	var BMI;
run;
title;

ods pdf close;

DM 'log; file "&outdir\&job._&onyen..log" replace';
