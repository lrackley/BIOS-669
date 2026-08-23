DM "log; clear; ";

*********************************************************************
*  Assignment:         REGX                                   
*                                                                    
*  Description:  	   Use prxmatch to find medications
*
*  Name:          	   Lauren Rackley
*
*  Date:               3/17/2021                          
*------------------------------------------------------------------- 
*  Job name:      	   REGX_lrackley.sas
*
*  Purpose:       Develop regular expressions to find patterns in OMRA1
*                                         
*  Language:      SAS, VERSION 9.4  
*
*  Input:         mets.omra_669
*
*  Output:        pdf output
*                                                                    
********************************************************************;
%LET job=REGX;
%LET onyen=lrackley;
%LET outdir=c:\bios 669\assignments;

OPTIONS NODATE MPRINT MERGENOBY=WARN VARINITCHK=WARN ;
ODS _ALL_ CLOSE;
FOOTNOTE "Job &job._&onyen run on &sysdate at &systime";

libname mets "C:\BIOS 669\METS";

options mprint mlogic symbolgen;
%macro printit(number=, regex=,title=);
data checkRegEx;
    set mets.omra_669;
    retain testRegEx;
    if _N_=1 then do;
        testRegEx = prxparse("&regex");
        if missing(testRegEx)then do;
            putlog 'ERROR: regex is malformed';
            stop;
        end;
    end;
    
    if prxmatch(testRegEx, strip(omra1));
run;

title "&number.. &title";
proc print data=checkRegEx;
    var omra1;
run;
title;
%mend;

ods html;
ODS PDF FILE="&outdir\&job._&onyen..PDF" STYLE=JOURNAL;
%printit(number=1, regex=m/ASPIRIN/i, title=All occurrences of ASPIRIN)
%printit(number=2, regex=m/ASPI*RIN/i, title=Aspirin or misspellings)
%printit(number=3, regex=m/ASPI*RIN.\d/i, title=Aspirin or misspellings with dosage information)
%printit(number=4, regex=m/RO..REM/i, title=ROSAREM or ROZREM)
%printit(number=5, regex=%nrstr(m/(L.*){3,}/i), title=Medications containing 3 or more Ls)
%printit(number=6, regex=m/traz[aio]done/i, title=All occurrences of Trazadone)
%printit(number=7, regex=m/\b.*pril\b/i, title=ACE Inhibitors)
%printit(number=8, regex=m/%/, title=Medications containing %)
%printit(number=9, regex=m/\d?.mg/i, title=Contains dosage info in mg)
%printit(number=10, regex=m/\d$/i, title=Ends with 1 or more digits)
%printit(number=11, regex=/^[^PRO]+PRO/i, title=Contains PRO but not at the beginning)
%printit(number=12, regex=%nrstr(m/^.{0,3}$/i), title=Medications with 3 or fewer chracters)
%printit(number=13, regex=%nrstr(m/[aeiou]{3,}/i), title=Medications with 3 or more consecutive vowels)
%printit(number=14, regex=%nrstr(/^\s*\S+(?:\s+\S+){4,}\s*$/), title=Medications with 4 or more words)
%printit(number=15, regex=m/\b^ser.*\b/i, title=Medications beginning with Ser)

ods pdf close;
DM 'log; file "&outdir\&job._&onyen..log" replace';


