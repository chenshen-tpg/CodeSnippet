

<!-- Start of picture text -->
NBN Thread State: 110<br>NBN Thread State: 100<br>Check installation address<br>Phase A: Commence<br>is valid.<br>Installation<br>Installation address  No<br>valid?<br>Yes New installation?<br>Yes<br>No NBN Thread State: 111<br>Installation  Wait for Address<br>Yes<br>commenced? to be changed.<br>NBN Thread State: 120<br>Packs have different  Yes Phase A: Send progress<br>No configurations or addresses?<br>e-mail.<br>No<br>No Address changed?<br>Yes<br>Service installed? Yes<br>No Start_Date > Today?<br>No Yes<br>Thread Need Help(18)<br>“NBN has been  StartTimer(xxxxx.T)<br>deinstalled”<br>A.2<br>Drawn by: Stephen Yong<br>Date: 1 September 2015<br><!-- End of picture text -->

Drawn by: Stephen Yong Date: 1 September 2015 Version: 1.0.1 



<!-- Start of picture text -->
A.2<br>NBN Thread State: 121<br># Delay cancellation for one day,<br>NBN Thread State: 200 Phase A: Wait for  NBN Thread State: 210 # to give a chance for any errors<br>Phase B: Wait for Payment commencement date # to be noticed before we<br>Phase B: Wait 1 day # proceed with something<br># irreversible<br>Start Date? No<br>No Proforma Timer B5 NBN voice-only? Yes<br>Expired?<br>Yes<br>Yes No A.3<br>Proforma<br>No Start 1-day Timer<br>Package expired Yes Created? (ADSLxxxxxxx.B1)<br>Or rejected?<br>Yes<br>No Shutdown thread<br>(including voip)<br>Timer Expiry? Yes<br>Set thread progress =<br>Start 30-day  DORMANT<br>Proforma items Proforma Timer<br>Yes<br>Unpaid or Cancelled? (ADSLxxxxxxx.B5) No<br>A.3<br>No Stop<br>Cancellation<br>No<br>Withdrawn?<br>Send Progress Email<br>Yes<br>B.3<br><!-- End of picture text -->



<!-- Start of picture text -->
B.3 A.3 C.3<br>Queue PRE-PORT Diversion<br>4<br>Request to VPT<br>NBN Thread State: 211 NBN Thread State: 278<br>NBN Thread State: 308<br>Phase B: Cancellation  Phase B: Commence VoIP<br>withdrawn 4 LNP Diversion Phase C: Send Access Appl<br>Create thread ADSLxxxxxxx.B4<br>With Progress = DORMANT<br>4<br>Delete thread ADSLxxxxxxx.B1<br>V Install VoIP? No NBN “no provision” No<br>Package?<br>NBN Thread State: 279<br>Create thread ADSLxxxxxxx.C2 Phase B: Await VoIP LNP  Yes Yes<br>with Progess = FAILED Diversion (PRE-PORT  C.4<br>response from VPT)<br>No data path provisioning<br>Keep Old Number? Yes required. Assume provisioning<br>B.5 phase was completed.<br>Set NBN Parameters:<br>No PID: PRI99999999999999999<br>Data: AVC9999999999999999<br>ADSLxxxxxxx.B4<br>No<br>Progress = IDLE?<br>Set VoIP Installation Status to<br>‘ Awaiting Service Activation ’<br>Yes<br>D.4<br>Installation Port<br>Yes<br>Provided?<br>No<br>A.4<br><!-- End of picture text -->



<!-- Start of picture text -->
C.4 A.4 D.4<br>Disable modifications<br>while provisioning NBN Thread State: 280 NBN Thread State: 320<br>Phase B: Commence VoIP  Phase C: Send Request to<br>Provisioning ACS (TR69)<br>NBN “voice only”<br>No<br>Package?<br>Create thread  Install VoIP? No Install VoIP? No<br>Yes ADSLxxxxxxx.C1<br>with Progress = DORMANT<br>Yes C.3 Yes<br>Create NOP thread<br>ADSLxxxxxxx.C1 Packs have different  Yes Queue ‘Add’<br>with Progress = SUCCESS speeds?<br>Request to VPT  Install<br>Yes<br>FTTB VDSL?<br>No Queue ‘Speed’<br>Request to JB2B<br>No<br>New pack not NBN  Create thread<br>Yes<br>(but old one was)? ADSLxxxxxxx.B6<br>With Progress = DORMANT<br>Install<br>No No<br>FTTB CPE?<br>Queue ‘Add’  Queue ‘Delete’  A.5 Yes<br>Request to JB2B  Request to JB2B<br>E.6<br>Queue ‘Add’<br>Request to ACS<br>4<br>Windup thread<br>ADSLxxxxxxx.C6<br>Create thread<br>ADSLxxxxxxx.C7<br>With Progress = DORMANT<br>C.10<br>D.6<br><!-- End of picture text -->



<!-- Start of picture text -->
A.5 B.5<br>NBN Thread State: 281 NBN Thread State: 307<br>Phase B: Await VoIP  Phase C: Wait for<br>Prevent further renewals<br>Provisioning Cancellation Completion if renewal method ==<br>ADSLxxxxxx.C1 Will Not Be Renewed<br>No<br>↑ Progress == SUCCESS?<br>V 4<br>Set ADSLxxxxxx.CI  Get $C2 = ADSLxxxxxx.C2<br>Progress = HELP Progress Yes Windup ADSLxxxxxx.C2<br>ADSLxxxxxx.T<br>No<br>Progress == KILLED?<br>Shutdown main thread<br>NBN Voice-only<br>Yes ADSLxxxxxx and cancel<br>ADSLxxxxxx.C1 Provisioning?<br>Yes Yes all voip plans<br>Progress == FAILED?<br>No<br>(First time)<br>Start 7-day Timer ADSLxxxxxx.T  No Start Followup Thread  End<br>ADSLxxxxxx.C2  Set $C2 = SUCCESS<br>with Progress = DORMANT<br>for NBN provisioning<br>response within 10 business<br>days.<br>ADSLxxxxxx.C11<br>No<br>Progress == SUCCESS?<br>Windup<br>ADSLxxxxxx.C1<br>Yes<br>4<br>Windup ADSLxxxxxx.C11<br>ADSLxxxxxx.T<br>No<br>Progress == SUCCESS? $C2 == SUCCESS? No<br>Cancellation confirmed:<br>Set $C2 = SUCCESS<br>Yes<br>Yes<br>B.6<br>Something has gone wrong  Set HP installation status =<br>with the application;  Awaiting Service Activation<br>currently do nothing<br><!-- End of picture text -->



<!-- Start of picture text -->
B.6 E.6 D.6<br>NBN Thread State: 321<br>$C2 == FAILED? No NBN Thread State: 399<br>Phase C: Wait for TR69<br>Phase C: Complete CoL<br>Response<br>Yes<br>B.5<br>Failure = ‘01’? No Commence using the<br>new NBN parameters ADSLxxxxx.C7<br>No<br>Progress = SUCCESS?<br>Yes<br>Yes<br>Flag that deinstallation failed Email   Bill CoL fee?<br>(or was cancelled) ias.dslcancelfail@tpg.com.au<br>Subj: DSL cancellation failed Windup thread<br>ADSLxxxxxx.C7<br>4<br>Yes<br>Restore a “best guess”<br>at the renewal conditions Start followup thread<br>ADSLxxxxxx.C11<br>Raise normal invoice or<br>“Wait for investigation of<br>cancellation failure” add to pending invoice<br>Restore the voice service(s)<br>Ie. send UN_SUSPEND to VPT A<br>Windup thread<br>Continue contract? Yes<br>ADSLxxxxxx.C2<br>Windup thread<br>ADSLxxxxxx.C2<br>No<br>4<br>B.5<br>Shutdown main thread<br>Restart contract<br>ADSLxxxxxx<br>End<br>E.7<br><!-- End of picture text -->



<!-- Start of picture text -->
E.7<br>Invoice setup fee if account is<br>setup with delayed invoicing.<br>LNP? Yes F.8<br>NBN Thread State: 420<br>Phase D: Wait for billing start Expire any existing packs  No<br>Delay the start of billing until cleared  purchased before this one. F.7<br>by a follow-up screen.<br>NBN Thread State: 410<br>Flag that the service<br>has been installed Phase D: Send VP request<br>to TR69<br>Windup thread<br>VAN customer? No ADSLxxxxxx.C7<br>Set date active on new pack<br>Yes<br>Create thread<br>ADSLxxxxxx.C7<br>NBN Thread State: 430<br>Process billing for VAN customer<br>NBN Thread State: 406 Phase D: Migrate STS to NBN<br>Phase D: Activate NBN plan<br>Queue ‘add’ request<br>to ACS<br>NBN Thread State: 400<br>Phase D: Inform customer of  Migrate STS<br>No<br>completion Determine which charge record  To NBN?<br>(if any) to activate. Search for  NBN Thread State: 411<br>first charge record that:<br>Phase D: Wait for TR69<br>1) isnt reversed or replaced Yes<br>2) doesn’t have an end date response<br>Replace existing package with<br>the new NBN package,  Queue NBN_MIGRATE<br>and charge any related fees. request to VPT<br>Set VP plan status as ‘Active’<br>ADSLxxxxxx.C7<br>Invoice contract termination fee  No<br>Progress == SUCCESS?<br>if customer was still in contract<br>on previous package.<br>Yes E.8<br><!-- End of picture text -->



<!-- Start of picture text -->
E.8 F.8<br>NBN Thread State: 480<br>NBN Thread State: 408 ADSLxxxxxx.LNP<br>Phase D: Await Original  No<br>Phase D: Start STS Porting thread exists?<br>Service Cancellation<br>Yes<br>V 4<br>LNP<br>Thread ADSLxxxxxx No<br>No NBN Porting? No Completed?<br>Progress == IDLE?<br>Yes<br>Yes Yes F.7<br>Delete thread<br>Send ‘completed’ email ADSLxxxxxx.LNP<br>No VP Plan == NBV?<br>4<br>Set thread ADSLxxxxx Yes<br>F.7<br>Progress = DORMANT<br>NBN Thread State: 481<br>Phase D: Cancel Original<br>Service ‘Cat D’ LNP? Yes<br>Cancel old sevice.<br>4<br>Move thread to state=999 and<br>progress=IDLE when done. No Start thread<br>ADSLxxxxxx.LNP<br>New service same<br>No<br>as old service? ADSLxxxxxx.LNP<br>No<br>thread exists? F.9<br>Yes<br>Yes<br>ADSLxxxxxx thread need help (34)<br>“Missing LNP thread”<br>NBN Thread State: 999<br>E.9<br>Phase D: Complete<br>F.8<br><!-- End of picture text -->



<!-- Start of picture text -->
E.9<br>LNP<br>Yes<br>Completed?<br>4<br>Delete thread  No<br>ADSLxxxxxx.LNP<br>LNP thread<br>No<br>state == 75?<br>F.7<br>Yes<br>4<br>Cut-over date<br>No<br>== today?<br>F.8 Yes<br>4<br>Set ADSLxxxxxx.LNP<br>thread state = 100<br><!-- End of picture text -->



<!-- Start of picture text -->
F.9<br>Set  main thread ADSLxxxxxx<br>Progress = DORMANT<br>NBN Thread State: 409<br>4<br>Phase D: Wait for STS porting<br>ADSLxxxxx thread<br>No<br>Progress == IDLE?<br>Yes<br>Thread<br>ADSLxxxxx.LNP No<br>exist?<br>Yes<br>ADSLxxxxx.LNP<br>Yes<br>State < 100?<br>No<br>F.8<br>Delete thread<br>ADSLxxxxxx.LNP<br>F.7<br><!-- End of picture text -->



<!-- Start of picture text -->
C.10<br>NBN Thread State: 301<br>Phase C: Wait for Access Appl<br>C2 == FAILED? No<br>Yes<br>Get C1 = ADSLxxxxxx.C1 Progress<br>Get C2 = ADSLxxxxxx.C2 Progress No C6 == DORMANT?<br>Get C4 = ADSLxxxxxx.C4 Progress<br>Get C6 = ADSLxxxxxx.C6 Progress Failure Code == 00? Yes<br>Yes<br>No<br>Yes C1 == FAILED?<br>Email customer C6 State == 1? No<br>advising of failure<br>ADSLxxxxxx.C1 thread No<br>Need help Yes<br>C1 == SUCCESS? No Windup ADSLxxxxxx.C2 Set C6 = FAILED<br>Yes<br>Start followup thread  Start followup thread<br>ADSLxxxxxx.C2 ADSLxxxxxx.C6<br>“Wait for NBN Provisioning  “Wait for Failure Response<br>C6 == FAILED? No<br>Response” from Customer”<br>Yes<br>Windup ADSLxxxxxx.C1 D.11<br>Start ADSLxxxxxx.LNP  C.11<br>thread if necessary<br><!-- End of picture text -->



<!-- Start of picture text -->
C.11 D.11<br>New NBN<br>Yes<br>Installation (‘B’)? C6 == SUCCESS? Yes<br>Delete any invoices for the<br>service (applicable for new<br>No<br>installs which purchase  No Resubmit provisioning<br>package up-front) request with the changed<br>parameters<br>No C4 == KILLED?<br>Email customer<br>C.3<br>advising of failure<br>Yes<br>Renew package? No<br>Yes Any equipment order?<br>Yes<br>No<br>Create NOP thread  # Order is complete (or cancelled)<br>Renewal method  # or there was no order.<br>No ADSLxxxxxx.C4<br>same as old?<br>with Progress = SUCCESS<br>Yes<br>Set C4 = SUCCESS<br>New NBN<br>No<br>Installation (‘B’)?<br>Yes Windup ADSLxxxxxx.C6 C2 && C4  Yes<br>== SUCCESS?<br>Restore old renewal<br>method details. No<br>Shutdown any thread  Windup ADSLxxxxxx.C2<br>which has active voip Windup ADSLxxxxxx.C4<br>C.10 D.4<br><!-- End of picture text -->

