#!/usr/bin/perl -w
# $Id: NBNThread.pl,v 1.81 2025/09/22 03:51:25 ian_j Exp $
#
#                 Copyright TPG Internet Pty Ltd - 2013
#

use strict;
require 'XASConfig.pl';  ConfigSubsys('default');
require "Thread.pl";
require 'NBN.pl';
require 'Util.pl';
require 'Security.pl';
use vars qw ($TH_SUCCESS $TH_FAILED $TH_IDLE $TH_KILLED $TH_DORMANT);
my $module_name = 'NBNThread.pl';

# NBN Provisioning Thread Manager

NBNThread::initialise ();

sub NBNThread::StartThread {
    exit if !CheckParamList (20120402, 5, @_);
    my ($version, $cust_id, $col, $extra_param, $thread_params) = @_;
    $thread_params = [] if !$thread_params;
    my $th_path = "ADSL$cust_id";
    my $params = "ttype=$col";
    $params .= " $extra_param" if $extra_param ne '';
    if (!ThreadCreate (20010816, $th_path, $module_name, $params, $cust_id)) {
	return 0;
    }
    # F is a speed change and we should not be doing operational line
    # testing for it.
    if ($col eq 'F') {
      ThreadParamSet (20110318, $th_path, undef, 'need_line_test', 0);
    }

    foreach my $p (@$thread_params) {
	$$p{state} = 0 unless defined $$p{state};
	ThreadParamSet (20110318, $th_path, $$p{state}, $$p{name}, $$p{value});
    }
    my $proc_id = NextID ('proc_id');
    NBNModifyParams (20040715, {cust_id=>$cust_id, proc_id=>$proc_id});

    Log ($cust_id, 'P043', $col);
    Log ($cust_id, 'P119', "$proc_id|0001");

    ThreadSetExecutable ($th_path);
    return 1;
} # NBNThread::StartThread

# Start an ADSL 'I' thread (ie one that cancels the existing service).
# This is used to cancel the old service at the end of a change of location.
sub NBNThread::StartIThread {
    exit if !CheckParamList (20120402, 6, @_);
    my ($version, $cust_id, $col, $extra_param, $thread_params, $success) = @_;
    $thread_params = [] if !$thread_params;
    my $th_path = "ADSLI$cust_id";
    my $params = "ttype=$col";
    $params .= " $extra_param" if $extra_param ne '';
    if (!ThreadCreate (20140415, $th_path, $module_name, $params, $cust_id,
		       $TH_IDLE, 0, $success, '', '', 0)) {
	return 0;
    }
    foreach my $p (@$thread_params) {
	$$p{state} = 0 unless defined $$p{state};
	ThreadParamSet (20110318, $th_path, $$p{state}, $$p{name}, $$p{value});
    }
    ThreadSetExecutable ($th_path);
    return 1;
} # NBNThread::StartIThread

my @matrix = (
#    step B  C  D  E  F  G  H  I  J  K  L  M  N  O
[qw (  0)],
[qw (1    0  Y  0  0  0  0  Y  0  0  0  0  0  Y  0)],
[qw (100  Y  0  Y  Y  Y  Y  0  0  Y  Y  0  0  Y  Y)],
[qw (110  Y  0  0  Y  0  Y  0  0  0  0  0  0  0  Y)],
[qw (111  Y  0  0  Y  0  Y  0  0  0  0  0  0  0  Y)],
[qw (120  Y  0  Y  Y  Y  Y  0  0  Y  Y  0  0  0  Y)],
[qw (121  Y  0  Y  Y  Y  Y  0  0  Y  Y  0  0  0  Y)],
[qw (200  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (203  Y  0  Y  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (202  Y  0  Y  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (210  0  0  0  0  0  0  0  0  Y  0  0  0  0  0)],
[qw (211  0  0  0  0  0  0  0  0  Y  0  0  0  0  0)],
[qw (278  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (279  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (280  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (281  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (290  0  0  0  0  0  0  0  0  Y  Y  0  0  Y  0)],
[qw (300  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (308  Y  0  0  Y  Y  Y  0  0  Y  0  0  0  Y  Y)],
[qw (301  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (304  0  0  0  0  0  0  0  0  0  Y  0  0  0  0)],
[qw (307  0  0  0  0  0  0  0  0  Y  Y  0  0  Y  0)],
[qw (320  Y  0  0  Y  1  Y  0  0  0  0  0  0  0  Y)],
[qw (321  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (390  0  0  Y  0  0  0  0  0  0  0  0  0  0  0)],
[qw (420  Y  0  0  0  0  0  0  0  0  0  0  0  0  0)],
[qw (400  Y  0  Y  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (404  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (405  Y  0  0  Y  0  Y  0  0  0  0  0  0  0  Y)],
[qw (406  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (408  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (409  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (412  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (413  Y  0  0  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (430  0  0  Y  Y  Y  Y  0  0  0  0  0  0  0  Y)],
[qw (480  Y  0  0  Y  0  Y  0  0  0  0  0  0  0  Y)],
[qw (482  0  0  0  Y  0  0  0  0  0  0  0  0  0  Y)],
[qw (483  0  0  0  Y  0  0  0  0  0  0  0  0  0  Y)],
[qw (481  0  0  0  Y  0  Y  0  0  0  0  0  0  0  Y)],
[qw (500  0  0  0  0  0  0  0  Y  0  0  0  0  0  0)],
[qw (501  0  0  0  0  0  0  0  Y  0  0  0  0  0  0)],
[qw (502  0  0  Y  0  Y  0  0  Y  0  0  0  0  0  0)],
[qw (503  0  0  0  0  0  0  0  Y  0  0  0  0  0  0)],
[qw (599  0  0  0  0  0  0  0  Y  0  0  0  0  0  0)],
[qw (998  Y  0  0  Y  0  Y  0  0  0  0  0  0  0  Y)],
[qw (999  Y  Y  Y  Y  Y  Y  Y  0  Y  0  0  0  Y  Y)],
);

if (@ARGV && ($ARGV[0] eq 'trace')) {
    $ARGV[0] = '';  # Allow reentrancy: prevent this being called again
    my $t = ThreadGet ($ARGV[1]);
    NBNThread::run_thread($t);
}

package NBNThread;

sub thread_type {
    my ($thread) = @_;
    my $type = '';
    if ($$thread{params} =~ m/ttype=(.)/o) { $type = $1; }
    return $type;
} # thread_type

sub matrix {
    my ($row, $col) = @_;
    my $colnum = (ord $col) - (ord 'A');
    for (my $rownum=0; defined $matrix[$rownum][0]; $rownum++) {
	if ($matrix[$rownum][0] eq $row) { return $matrix[$rownum][$colnum]; }
    }
    return '';
} # matrix

sub get_next_row {
    my ($row) = @_;
    my $rownum;
    for ($rownum=0; defined $matrix[$rownum][0]; $rownum++) {
	if ($matrix[$rownum][0] eq $row) { $rownum++; last; }
    }
    return $matrix[$rownum][0] ? $matrix[$rownum][0] : '';
} # get_next_row

package main;

sub NBNThread::run_thread {
    my ($thread) = @_;
    return 0 unless $thread;

    SecureAccess ('*');

    my $cust_id = $$thread{cust_id};
    my $inst = NBNParamsGet (20040715, $cust_id);
    if (!$inst) {
	return ThreadNeedHelp ($thread, 7);
    }
    # occaisonally we want to suppress emails and sms to customers. Copy to $inst 
    # because that it passed down into the bowels of the beast where it is needed
    $inst->{ 'silent' } = ThreadParamGet (20110318, $thread->{ 'path' }, undef, 'silent', '0');

    if ($$thread{path} =~ m/\.B3$/o) {
	require 'AdslThreadComm.pl';
        return run_threadB3 ($thread, $inst, $cust_id, 0); 
    }

    if ($$thread{path} =~ m/\.E1$/o) {
	my $next_state = NBN::run_thread_row ($$thread{state}, '-', '',
					      $thread, $inst);
	ThreadSet ($thread, $next_state) if $next_state;
	return;
    }

    # get the thread type (column) from the parameters
    my $type = NBNThread::thread_type ($thread);

    my $row = $$thread{state};
    my $state = '';
    my $diag = !$Config::ProductionSystem;
    PrintCGIHdr() if $diag;
    print "NBN Loop start: $cust_id: '$row'<BR>\n" if $diag;
    while ($row ne '') {
        print "NBN Looping: $cust_id: '$row' '$state'<BR>\n" if $diag;
        print "NBN matrix ('$row', '$type') = " .
	    NBNThread::matrix ($row, $type) . "<BR>\n" if $diag;
	my $row_param = NBNThread::matrix ($row, $type);
	if (!$row_param) {
            print "NBN matrix ('$row', '$type') failed<BR>\n" if $diag;
	    $row = NBNThread::get_next_row ($row);
	} else {
	    $state = $row;           # force update of state, even if
				     # run_thread_row doesn't return a value
	    my $next_state = NBN::run_thread_row ($row, $type, $row_param,
						  $thread, $inst);
	    last if !defined $next_state;
	    $state = $next_state;
	    last if $state eq $row;  # state hasn't changed: no point retrying
	    ThreadSet ($$thread{path}, $state) if $state ne '';
	    if (defined $NBNThread::SingleStep && $NBNThread::SingleStep) {
	      last;
	    }
	    $row = $next_state;
	}
    }
    print "NBN Loop exit: $cust_id: '$row' '$state'<BR>\n" if $diag;
    ThreadSet ($$thread{path}, $state) if $state ne '';
} # NBNThread::run_thread

sub NBN::run_thread_row {
    my ($state, $ttype, $state_param, $thread, $inst) = @_;
    my $adsl = $inst;   ## MORE WORK:  Delete all references to this!

    my $my_thread = $$thread{path};
    my $cust_id = $$thread{cust_id};

    if ($state == 1) {
	# This is a blocking thread: set it to dormant to prevent using CPU
	ThreadSet ($thread, undef, $TH_DORMANT);
    } # state == 1

    if ($state == 100) {
	# Sanity check: is the installation status correct
	if ($ttype eq 'B') {
	    if ($$inst{inst_st} != 0) {
		ThreadNeedHelp ($my_thread, 18);  # illegal inst_st value
		return;
	    }
	} elsif ($ttype eq 'E') {
	} else {
	    if ($$inst{inst_st} != 1) {
		ThreadNeedHelp ($my_thread, 18);  # illegal inst_st value
		return;
	    }
	}

	if ($$inst{xfr_type} > 0) {
	    Log ($cust_id, 'P224', "$cust_id|$$adsl{proc_id}|$$inst{xfr_type}");
	    Log ($cust_id, 'P225', "$cust_id|$$adsl{proc_id}|$$inst{cadate}")
		if ($$inst{cadate} ne '0000-00-00 00:00:00');
	}
        # Create and send progress e-mail
        if (my $email = NBNThread::GetStateParams100($ttype)) {
            if (!NBNSendEmail1 ($inst, $email, $thread)) {
                ThreadNeedHelp ($my_thread, 22);
                return;
            }
        }

	return 110;
    } # state == 100

    if ($state == 110) {
        require 'ProvDetails.pl';
	my $temp = ThreadParamGet (20110318, $my_thread, undef, 'address', '');
	my $pdetails = ProvDetails::Get($$inst{adsl_prov});
	my $address = eval $temp;
        my ($rc, $addr, $err) = NBNValidateAddress (20140715, $address, 1);
	# Check the address is valid.  If not, start a followup to get someone
	# to fix it.
	if (!$rc) {
	  require 'Wholesaler.pl';
	  require 'User.pl';
	  my $user = GetUserDetailsFromUsernum($cust_id);
	  my $wholesalerd = GetWholesalerDetails($$user{wholesaler});
	  if (!$wholesalerd || $$wholesalerd{CHECK_PROV_ADDR}  ||
	        (!$$wholesalerd{CHECK_ADDR_PROV} && 
		       $$pdetails{FORCE_WSALE_ADDR_CHECK})) {
	      # The address has errors - start a followup

	      # The first time through, also send the welcome email -
	      # this contains the CSG waiver that must be sent within 3 days,
	      # even though we know the address is wrong.  Another will be
	      # sent after the address is corrected.
	      if (ThreadParamGet (20110318, $my_thread, undef, 'address', 0) &&
		  (my $email = NBNThread::GetStateParams110($ttype))) {
		  if (!NBNSendEmail1 ($inst, $email, $thread)) {
		      ThreadNeedHelp ($my_thread, 22);
		      return;
		  }
	      }

	      require 'Followup.pl';
	      ThreadParamSet (20110318, $my_thread, undef, 'address',
			      uneval_hashref ($address));
	      ThreadParamSet (20110318, $my_thread, undef, 'address_err',
			    uneval_arrayref ($err));
	      if (!StartFollowup (20101027, "$my_thread.A1", 0, $cust_id,
				  'followaddr.cgi', 'ADDR', 'NBN1', '',
				  'Correct NBN service address')) {
		  ThreadNeedHelp ($my_thread, 25);
		  return;
	      }
	      ThreadSet ($thread, 111, $TH_DORMANT);
	      return 111;
	  }
	}
	$$address{cust_id} = $cust_id;
	NBNModifyParams (20040715, $address);

	# Update any phone plans to include the DPID
	require 'VPhone.pl';
	my $serv_add = $$address{serv_add};
	my @phones = VPPlanNTDSearch (20170522, $cust_id, $$inst{prod_inst},
				      undef, undef, {not_cancelled=>1}, undef,
				      $$inst{adsl_prov}, undef);
	foreach my $phone (@phones) {
	    VPPlanUpdateAddr (20090515, $$phone{plan_id}, $serv_add);
	}

        # Create and send progress e-mail
        if (my $email = NBNThread::GetStateParams110($ttype)) {
            if (!NBNSendEmail1 ($inst, $email, $thread)) {
                ThreadNeedHelp ($my_thread, 22);
                return;
            }
        }
	ThreadParamSet (20110318, $my_thread, undef, 'address', undef);
	ThreadParamSet (20110318, $my_thread, undef, 'address_err', undef);
	return 120;
    } # state == 110
    
    
    if ($state == 111) {
	return if $$thread{progress} != $TH_IDLE;

	# The address has been changed: retest it
	require 'Followup.pl';
	FollowupDelete (20010926, "$my_thread.A1", 0, 'Address updated');
	ThreadDelete (20010816, "$my_thread.A1", undef);
	return 110;
    } # state == 111

    if ($state == 120) {
	# Determine if processing is to commence in the future
	my $today = Today();
	my $start_date = ThreadParamGet (20110318, $my_thread, undef,
				      'change_date', $today);
	if ($start_date > $today) {
	    # Delay processing until the requested date
	    require 'Timer.pl';
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0045");
	    Log ($cust_id, 'P149', "$cust_id|$start_date");
	    ThreadSet ($thread, 121, $TH_DORMANT);  # Wait for the timer
	    StartTimer (20081203, "$my_thread.T", 0, $start_date, $cust_id,
			"movethread:${my_thread}::$TH_IDLE:121:$TH_DORMANT");
	}
	return 121;
    } # state == 120
    
    
    if ($state == 121) {
	return if $$thread{progress} != $TH_IDLE;

	# determine whether the package is free or not
	my $inv_num = ThreadParamGet (20110318, $my_thread, undef,
				      'inv_num', 0);
	if ($inv_num == 0) {
	    # inv_num == 0 means no proforma was created: the pack is free
	    # or was paid by invoice
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0002");
	    return 203;
	}

	# Start B5: start 30 day timer
	require 'Timer.pl';
	StartTimer (20051012, "$my_thread.B5", '30D', 0);
	Log ($cust_id, 'P119', "$$adsl{proc_id}|0002");

	return 200;
    } # state == 121

    if ($state == 200) {
	require 'AdslThreadComm.pl';

	$$inst{inv_num} = ThreadParamGet (20110318, $my_thread, undef,
					  'inv_num', 0);

	# Check the status of the proforma
	if (!check_proforma ($inst, $my_thread, $ttype)) {
	    # The proforma has not been paid yet - check timers and package.

	    # Check if the B5 Timer has expired.  If it has, the thread will
	    # have been cancelled: exit
	    if (!check_proforma_timer ($inst, $my_thread, 'B5')) { return; }

	    # Determine the current package status.  If it's been rejected,
	    # the thread will have been shut down.  If not, we need to wait for
	    # the proforma to be paid or time out.  Either way, exit.
	    check_pkg_status ($inst, $my_thread);
	    return;
	}

	# all items have been paid - continue processing
        require "BundleDetails.pl";
	my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
        my $cat = NBN_event_category( \%details );
        log_event( 20211011, $cust_id, "$cat\_PAYMENT_RECEIVED" );        
	if ( $thread->{ "params" } =~ m/voip=(\d+)/o ) {
            log_event( 20211011, $cust_id, "VPHONE_PAYMENT_RECEIVED" );        
	}

	ThreadWindup ("$my_thread.B5");
	Log ($cust_id, 'P119', "$$adsl{proc_id}|0003");

	# Start timer to send welcome email after 24 hours
        my $ttype = thread_type ($thread);
        if ($ttype eq 'B') {
            require 'Timer.pl';
            StartTimer (20081203, "EM$cust_id.T1", '1D', 0, $cust_id,
                        "sub:AdslThreadComm.pl:SendWelcomeEmail($cust_id)");
        }

	# Create and send progress e-mail
	if (my $email = NBNThread::GetStateParams200 ($ttype)) {
	    if (!NBNSendEmail1 ($inst, $email, $thread)) {
		ThreadNeedHelp ($my_thread, 22);
		return;
	    }
	}
	return 203;
    } # state == 200
    

    if ($state == 203) {
	require 'BundleDetails.pl';
	require 'AdslThreadComm.pl';
	my %pkg_details = Bundle::GetPkgDetails ($$inst{bundle_type});
	if (!ThreadCreate (20010816, "$my_thread.B3", $module_name,
			   '', $cust_id)) {
	    ThreadNeedHelp ($my_thread, 16);
	    return;
	}
	# Allocate an IP address from a pool, if appropriate
	my $thread = ThreadGet ("$my_thread.B3");
	run_threadB3 ($thread, $inst, $cust_id, \%pkg_details);
	return 202;
    } # state == 203
    
    
    if ($state == 202) {
	# Wait for the B3 thread to complete
	my $B3 = ThreadProgress ("$my_thread.B3");
	if ($B3 == $TH_SUCCESS) {
	    ThreadWindup ("$my_thread.B3");
	    return 278;
	}
	if ($B3 == $TH_FAILED) {
	    shutdown_thread_with_voip ($my_thread, $inst);
	}
    } # state == 202

    if ($state == 210) {
	# Delay cancellation for one day, to give a chance for any errors
	# to be noticed before we proceed with something irreversible
	require 'BundleDetails.pl';
	my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
	if ($details{ADSL_PROV} eq 'nbn_vo') {
          return 278;
	}
	require 'Timer.pl';
	StartTimer (20081203, "$my_thread.B1", '1B', '', $cust_id,
		    "movethread:$my_thread:278:${TH_IDLE}:210:${TH_DORMANT}");
	ThreadSet ($thread, 210, $TH_DORMANT);
	Log ($cust_id, 'P119', "$$adsl{proc_id}|0044");
    } # state == 210
    
    
    if ($state == 211) {
	# The cancellation has been withdrawn before the timer expired:
	# pretend that the withdrawal has been submitted and then withdrawn
        require "BundleDetails.pl";
	my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
        my $cat = NBN_event_category( \%details );
        log_event( 20211011, $cust_id, "$cat\_CANCELLATION_WITHDRAWN" );
	ThreadDelete (20010816, "$my_thread.B1", undef);
	ThreadCreate (20010816, "$my_thread.C2", 'ThreadNOP.pl',
		      ' fail=01', $cust_id);
	ThreadSet ("$my_thread.C2", undef, $TH_FAILED, undef);
	return 307;
    } # state == 211
    

    if ($state == 278) {
	# Divert the phone line while the port is happening
	my $rc;
	if (!($$thread{params} =~ m/voip=(\d+)/o)) {
	    return 308;   # There is no VoIP associated with this installation
	}
	if ($$thread{params} =~ m/swapvoip/o) {
	    return 308;   # Keeping the old number: Changeover gets done later
	}
	my $plan_id = $1;
        # Set status to 'awaiting service activation'
	require 'VPhone.pl';
        my ($rv, $err)=VPPlanStatus (20090515, $cust_id, $plan_id, 2);
	NBNModifyParams (20040715, {cust_id=>$cust_id, thread_st=>1});

	if (!($$thread{params} =~ m/port=[^ ]+/o)) {
	    return 280;   # There is no port associated with this installation
	}

	# Request the diversion
	require 'VPhoneThread.pl';
	$rc = VPT_queue_PrePort ($plan_id, 'PRE_PORT');
	if ($rc) { 
	  ThreadSet ($thread, 279, $TH_DORMANT);
	  # Start a thread to watch for completion of the diversion request
	  ThreadCreate (20110211, "$my_thread.B4", "ThreadNOP.pl",
		        '', $cust_id, $TH_DORMANT, 0,
		        "movethread:$my_thread:280:$TH_IDLE:279:$TH_DORMANT",
			'', '');

          Log ($cust_id, 'P119', "$$adsl{proc_id}|0005");
          return 279; 
        } else { 
            ThreadNeedHelp ($my_thread, 27); 
    }
    } # state == 278
    

    if ($state == 279) { return; }  # This state is moved on by VPhoneThread.pl

    if ($state == 280) {
	# Commence VoIP provisioning
	my $rc;
	if (!($$thread{params} =~ m/voip=(\d+)/o)) {
	    return 308;   # There is no VoIP associated with this installation
	}
	require 'VPhone.pl';
	require 'VPhoneThread.pl';
	my $plan_id = $1;
	my $plan = VPPlanGet (20090515, $plan_id);
	if (!$plan) { ThreadNeedHelp ($thread, 27); return; }

        log_event( 20211011, $cust_id, "VPHONE_PROVISION_REQUESTED" );                
	$rc = VPT_queue_Add ($plan);
	if ($rc) { 
	  ThreadSet ($thread, 281, $TH_DORMANT);
	  # Start a thread to watch for completion of the Add request
	  ThreadCreate (20110211, "$my_thread.B6", "ThreadNOP.pl",
		        '', $cust_id, $TH_DORMANT, 0,
		        "movethread:$my_thread:300:$TH_IDLE:281:$TH_DORMANT",
			'', '');

	  Log ($cust_id, 'P119', "$$adsl{proc_id}|0047");
	  return 281;
        } else { 
            ThreadNeedHelp ($my_thread, 27); 
	}
    } # state == 280
    
    
    if ($state == 281) { return; }  # This state is moved on by VPhoneThread.pl

    if ($state == 290) {
	# Suspend the voice service(s)
	require 'VPhone.pl';
	require 'VPhoneThread.pl';
	my @vp = VPPlanNTDSearch (20170522, $cust_id, $$inst{prod_inst},
				  undef, undef, { not_cancelled => 1 }, undef, undef, undef);
    # This is the preferred version, but I don't have time to test it now.  Lisa
    # will need to do it when she fixed her other "bug".  GDB 20180122
    #   my @vp = VPPlanNTDSearch (20170522, $cust_id, $$inst{prod_inst},
    #                 undef, undef, {}, undef,
    #                 $$inst{adsl_prov}, undef);
	foreach my $vp (@vp) { VPT_queue_Suspend ($vp, 'Suspend'); }
	return 308; 
    } # state == 290
    

    if ($state == 300) {
	# Set status to 'Installation Stage 2'
	if ($$thread{params} =~ m/voip=(\d+)/o) {
	    my $plan_id = $1;
	    require 'VPhone.pl';
	    my ($rv, $err)=VPPlanStatus (20090515, $cust_id, $plan_id, 5);
	}
	return 308;
    } # state == 300
    

    if ($state == 308) {
	# Create followup to allow staff to enter the order into NBN
	require 'Followup.pl';
	require 'BundleDetails.pl';
	my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
	if ($details{ADSL_PROV} eq 'nbn_np') {
	    # No data path provisioning is required for "no provision"
	    # packages.
	    # Make the thread assume that the provisioning phase was completed.
	    NBNModifyParams (20040715, {cust_id=>$cust_id,
					prod_inst=>'PRI999999999999999',
					data_avc=>'AVC999999999999999'});
	    return 320;
	}
	NBNModifyParams (20040715, {cust_id=>$cust_id, thread_st=>1});
	if ($details{ADSL_PROV} eq 'nbn_vo') {
	    # No data path provisioning is required for voice-only packages.
	    # Make the thread assume that the C1 phase was completed.
	    require 'ThreadNOP.pl';
	    if (!ThreadNOPCreate ("$my_thread.C1", $TH_SUCCESS, $cust_id)){
		ThreadNeedHelp ($my_thread, 25);
		return;
	    }
	    ThreadWindup ("$my_thread.C6"); 
	    return 301;
	}
        my $cat = NBN_event_category( \%details );
	if ($$inst{adsl_prov} =~ m/^FTTB_(\w+)$/) {
	  my $subtype = $1;
	  require 'JB2B.pl';
	  # This goes out to the B2B provisioning system
          if (!ThreadCreate (20140415, "$my_thread.C1", "ThreadNOP.pl",
			     '', $cust_id, $TH_DORMANT, 0, '', '', '', 1)) {
	      ThreadNeedHelp ($my_thread, 25);
	      return;
	  }
	  if ($ttype eq 'F') {
	      JB2B::QueueSpeed ($cust_id, "$my_thread.C1", $my_thread);
	  } elsif (($ttype eq 'J') || ($ttype eq 'K') || ($ttype eq 'N')) {
              log_event( 20211011, $cust_id, "$cat\_DEPROVISION_REQUESTED" );        
	      JB2B::QueueDel ($cust_id, "$my_thread.C1", $my_thread);
	  } else {
              log_event( 20211011, $cust_id, "$cat\_PROVISION_REQUESTED" );        
	      JB2B::QueueAdd ($cust_id, "$my_thread.C1", $my_thread);
	      StartFollowup (20101027, "$my_thread.C12", "0", $cust_id,
			     'follownbn.cgi', 'NEQU1', '', '',
			     'Wait for MDU type response');
	  }
	} else {
	    require 'JB2B.pl';
	    # This goes out to the B2B provisioning system
            if (!ThreadCreate (20140415, "$my_thread.C1", "ThreadNOP.pl",
	   	     '', $cust_id, $TH_DORMANT, 0, '', '', '', 1)) {
	        ThreadNeedHelp ($my_thread, 25);
	        return;
	    }
	    if ($ttype eq 'F') {
	      JB2B::QueueSpeed ($cust_id, "$my_thread.C1", $my_thread);
	    } elsif (($ttype eq 'J') || ($ttype eq 'K') || ($ttype eq 'N')) {
              log_event( 20211011, $cust_id, "$cat\_DEPROVISION_REQUESTED" );        
	      JB2B::QueueDel ($cust_id, "$my_thread.C1", $my_thread);
	    } else {
              log_event( 20211011, $cust_id, "$cat\_PROVISION_REQUESTED" );        
	      JB2B::QueueAdd ($cust_id, "$my_thread.C1", $my_thread);
	      StartFollowup (20101027, "$my_thread.C19", "0", $cust_id,
			     'follownbn.cgi', 'NPROV5', $ttype, '',
			     'Wait for service parameters');
	    }
	}
	Log ($cust_id, 'P119', "$$adsl{proc_id}|0009");
	ThreadWindup ("$my_thread.C6"); 
	return 301;
    } # state == 308
   

    if ($state == 301) {
	# Wait for the C1..C6 threads to complete
	my $C1 = ThreadProgress ("$my_thread.C1");
	my $C2 = ThreadProgress ("$my_thread.C2");
	my $C12 = ThreadProgress ("$my_thread.C12");
	my $C13 = ThreadProgress ("$my_thread.C13");
	my $C14 = ThreadProgress ("$my_thread.C14");
	my $C15 = ThreadProgress ("$my_thread.C15");
	my $C19 = ThreadProgress ("$my_thread.C19");
	my $C4 = ThreadProgress ("$my_thread.C4");
	my $C6 = ThreadProgress ("$my_thread.C6");
	my $params = NBNThread::GetStateParams301($ttype);


	if ($C1 == $TH_FAILED) {
	    ThreadNeedHelp ("$my_thread.C1");
	}
	if ($C1 == $TH_SUCCESS) {
	    # Start C2: Wait for provisioning to complete
	    require 'Followup.pl';
	    require 'AdslThreadLNP.pl';
            require 'PkgDetails.pl';
	    require 'ProvDetails.pl';

            my $zero_conf = ThreadParamGet(20110318, $my_thread, undef, 'need_zeroconf', 0);
            my $temp = 'NPROV2';
	    my $pdetails = ProvDetails::Get($$inst{adsl_prov});

            if ($$inst{adsl_prov} =~ m/^FTTB/o) { $temp = 'NPROV3'; } 
            StartFollowup (20101027, "$my_thread.C2", "0", $cust_id,
	                 'follownbn.cgi', $temp, $ttype, '',
		         'Wait for NBN provisioning response');
            if ($thread->{ params } !~ m/voip=(\d+)/) { 
                #  need dummy C14 (ACS) and C13 (MVACS) when we don't have phone
                ThreadCreate (20170406, "$my_thread.C14", "ThreadNOP.pl",
                             '', $cust_id, $TH_SUCCESS, 0, '', '', '', 0,
		              1);
                ThreadCreate (20170406, "$my_thread.C13", "ThreadNOP.pl",
                          '', $cust_id, $TH_SUCCESS, 0, '', '', '', 0,
                          1);

                # ensure any old phone is cancelled
                require 'VPhone.pl';
                my @sts = xPPlanSearch (20100205, $cust_id, '', '', {not_cancelled=>1},
                                        'STS');
                push @sts, xPPlanSearch (20100205, $cust_id, '', '', {not_cancelled=>1},
                                         'NBV');
                push @sts, xPPlanSearch (20100205, $cust_id, '', '', {not_cancelled=>1},
                                         'VPP');
                if (scalar( @sts ) == 1) { 
                    my $plan_id = $sts[0]->{ plan_id };
                    ThreadParamSet(20110318, $my_thread, undef, 'col_cancel_sts', 'cancel=$plan_id');
               }
	    }  
            if (!$zero_conf) {
                my $sn = NBNGetSerialNumber($cust_id, 0);
                my $var = 'Z';
                if ($$thread{params} =~ m/pkg_var=(.)/o) { $var = $1; }
                my $byod = $var eq "L" || $var eq 'M' ? 1 : 0;
        
                if (( $sn == 0 && $byod ) || (( substr($sn,0,1) eq '-') && 
		      ($sn <= -2 && $sn >= -4 ))) {
                    #  need dummy C15 when we don't have equipment
                    ThreadCreate (20170406, "$my_thread.C15", "ThreadNOP.pl",
                             '', $cust_id, $TH_SUCCESS, 0, '', '', '', 0,
	              1);
       
                } else {  
                    # previous equipment to configure
                    ThreadParamSet(20110318, $my_thread, undef, 'need_zeroconf', 1);                         
                }  
            }  
	    ThreadWindup ("$my_thread.C1");

	    # Consider whether a porting thread needs to be started
	    my $rv = AdslThreadLNP::start_thread ($thread);
	    Log ($cust_id, 'P119', "$$inst{proc_id}|0011") if $rv;
	}
	if ($C2 == $TH_FAILED) {
	    # start C6: Wait for failure response from customer
	    require "AdslPrint.pl";
	    require 'Followup.pl';
	    my ($C2thread, $fail, $eta);

	    # extract the failure type (and extra params) from the C2 thread
	    $C2thread = ThreadGet ("$my_thread.C2");
	    if (!$C2thread ||
		($$C2thread{params} !~ m/fail=(..)/o)) {
		ThreadNeedHelp ($my_thread, 20);
		return;
	    }
	    $fail = $1;
	    $eta = '';
 
	    # Advise the customer of the failure
	    if ($fail ne '00') {
		if (!NBNSendLetter ($cust_id, "$$params{adsl_fail}$fail.em",
				    0, 0, $inst)) {
                    ThreadNeedHelp ($my_thread, 22); 
                }
	    }
            require 'Followup.pl';
	    ThreadWindup ("$my_thread.C2");
	    FollowupDelete (20010926, "$my_thread.C19", 1,
	                     "Provisioning complete");
	    ThreadWindup ("$my_thread.C19");
	    ThreadWindup ("$my_thread.C12");
	    if ($$thread{params} =~ m/voip=(\d+)/) {
	      require 'NBV.pl';
	      NBV::ACS_Delete_Q($1);
	      NBV::ACS_MV_Q_Delete (20190104, $cust_id, $1, 0);
	    }

	    Log ($cust_id, 'P190', "$cust_id|$fail|$eta");
	    StartFollowup (20010926, "$my_thread.C6", '45D', $cust_id,
			   'followadsl.cgi', 'TADSL8', '',
			   'Wait for failure response from customer');
	    NBNModifyParams (20040715, {cust_id=>$cust_id, thread_st=>2});
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0014");
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0015");
	}
	if ($C6 == $TH_DORMANT) {
	    my $c6 = ThreadGet ("$my_thread.C6");
	    if ($c6 && ($$c6{state} == 1)) {
		# Thread has timed out: assume the account is to be cancelled
		$C6 = $TH_FAILED;
		Log ($cust_id, 'P041', $cust_id);   # response timeout
	    }
	}
	if ($C6 == $TH_FAILED) {
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0016");
	    if ($ttype eq 'B') {
		# Delete any invoices for the service - this is only applicable
		# for new installs (which purchase the package up-front).
		require 'GPackage.pl';
		require 'ALineItem.pl';
		require 'Payment.pl';

		# Work out the package id
		my $pkg_id = 0;
		my @pkg = PackageSearch (20030612, '', $cust_id, 'future',
					 $$adsl{pkg_type});
		if (@pkg) { $pkg_id = $pkg[ $#pkg ]->{pkg_id}; }

		# locate any paid invoice or unpaid proforma items for the
		# package
		my $head_id = GetHeadCust (20020712, $cust_id, 0);
		my @li = GetLineItemFromPkg (20020124,$head_id,$pkg_id,'TIH');
		my $inv_ref = '';  my $inv_type = '';
		foreach my $line_id (@li) {
		    my $li = LineItemGet (20011207, $line_id);
		    next if !$li;
		    if ((($$li{li_status} <= 2) && ($$li{litype} ne 'T')) ||
			(($$li{li_status} == 0) && ($$li{litype} eq 'T'))) {
			$inv_ref = $$li{'ref'};
			$inv_type = $$li{litype};
			last;
		    }
		}
                
		# now locate the whole invoice; select line items to reverse
		my @reverse = ();
		@li = ();  my $found_pkg = 0;
		@li = LineItemSearch (20070823, $$adsl{coy}, $inv_type,
                              $inv_ref, '', '', '','','', '','','') if $inv_ref;
		foreach my $li (@li) {
		    if ($$li{description} =~ m/^!PKG.......\($pkg_id\)/) {
			$found_pkg = 1;
			push @reverse, $$li{line_id};
		    } elsif (($$li{description} =~ m/^!SETUP\./o) &&
			     $found_pkg) {
			push @reverse, $$li{line_id};
		    } else {
			$found_pkg = 0;  # only reverse a setup fee if it
			# immediately follows the package fee item: prevent
			# reversing setup fees for non-related packs.
		    }
		}
		# Reverse the invoice(s)
		FullReversal (19991007, Today(), $cust_id,
			      'Customer informed: NBN is not available to ' .
			      'specified location', 'X', @reverse) if @reverse;
            } # if ($ttype eq 'B')

	    # E-mail the customer advising of failure
	    require 'GRenewal.pl';
	    require 'AdslThreadComm.pl';
	    if (!NBNSendLetter ($cust_id, $$params{failure}, 0, 0, $inst)) {
		ThreadNeedHelp ($my_thread, 22);
	    }

	    my $rnw = GetPkgRenewal ($cust_id);
	    if ($rnw && ($$rnw{pkg_type} == $$inst{pkg_type}) &&
		($ttype eq 'B')) {
		# Restore the old renewal method details.  This is only needed
		# for new installations: for others the existing
		# package type will be different to the new one already.
		restore_old_renewal ($cust_id, $inst, $my_thread);
	    }
	    require 'Util.pl';
	    Log ($cust_id, 'P185', "$cust_id|$$inst{location_id}");
	    ThreadWindup ("$my_thread.C6");

	    # determine if there is still a phone service active: if so,
	    # just stop the thread, do not cancel the phone service
	    my ($adsl, $inprog) = NBNParamsGet (20040715, $cust_id);
   
    #       # There's a new STS plan: allow cancellation of home phone
		shutdown_thread_with_voip ("$my_thread", $inprog);
	    return;
        } #if
	if ($C6 == $TH_SUCCESS) {
	    # Resubmit the provisioning request with the changed parameters
	    return 308;
	}

	if ($C4 == $TH_KILLED) {
	  # Determine if the equipment order(s) are complete.  The absence of
	  # an order thread implies that the order is complete, or that there
	  # is no order.
          require 'WhOrder.pl';
          my $ordernum = ThreadParamGet (20110318, $my_thread, undef,
					   'ordernum', 0);
          if ($ordernum) {
  	    my @order = WhOrderSearch (20010828, $ordernum, '', '' );
	    if ($order[0]->{status} >= 3) {
	      # order is complete  or cancelled
	      $ordernum = 0;
            }
	  }
          if (!$ordernum) {
	      # Now check to see if there is a separate order for a replacement
	      # NTD.  Both of orders need to be complete to continue.
	      $ordernum = ThreadParamGet (20110318, $my_thread, undef,
					   'ordernum_ntd', 0);
	      if ($ordernum) {
		  my @order = WhOrderSearch (20010828, $ordernum, '', '' );
		  if ($order[0]->{status} >= 3) {
		      # order is complete  or cancelled
		      $ordernum = 0;
		  }
	      }
	  }

          if (!$ordernum) {
	     # The order is complete, or there was no order.  Create a
	     # 'SUCCEEDED' C4 thread.
	     require 'ThreadNOP.pl';
	     if (!ThreadNOPCreate ("$my_thread.C4", $TH_SUCCESS, $cust_id)){
	        ThreadNeedHelp ($my_thread, 14);
	        return;
     	     }
   	     $C4 = $TH_SUCCESS;
          }
        }
        if ($C2 == $TH_SUCCESS) {
	  # OLT
	  # The 'need_line_test' thread parameter can be used to skip the line
	  # test on an individual basis - normally used when creating a thread
	  # for porting a phone number after the installation has completed.  In
	  # such cases, the line test is not required.
          
	  require 'ProvDetails.pl';
          my $exist = ThreadGet("$my_thread.E1");
          if (!$exist) {
            require 'ProvDetails.pl';
            my $temp = ThreadParamGet (20110318, $my_thread, undef,
	                                               'need_line_test', 1);
            my $pdetails = ProvDetails::Get($$inst{adsl_prov});
            if ($pdetails && $$pdetails{CHECK_OPERATIONAL} && $temp) {
              require 'Timer.pl';
	      ThreadCreate (20170406, "$my_thread.E1", $module_name, '',
	                         $cust_id, $TH_DORMANT, 601, '', '', '', 0, 0);
	      StartTimer (20081203, "$my_thread.E1.E4", '90m', '', $cust_id,
	                ["movethread:$my_thread.E1:600:${TH_IDLE}:601:${TH_DORMANT}",
	                 "expedite:$my_thread.E1"]);
              if ($thread->{ params } !~ m/voip=(\d+)/) {
                  # no voip so don't need line test 
                  ThreadCreate (20170406, 
                    "$my_thread.E1.E3", 
                    $module_name, 
                    '',
                                $cust_id, 
                    $TH_SUCCESS, 
                    601, 
                    '', 
                    '', 
                    '', 
                    0, 
                    0
          );
          }

	    } else {
	      # make sure further processing knows we didn't kick off the
	      # E1
              ThreadParamSet (20110318, $my_thread, undef,
	                                   'need_line_test', 0);
	    }

	  }
	}


	if ($C4 == $TH_SUCCESS) {
	  my $jb2b_order_id = ThreadParamGet (20110318, $my_thread, undef,
	                                    'jb2b_order_id', 0);
          if ($jb2b_order_id) { # we have one, so continue
            my $self_install = ThreadParamGet (20110318, $my_thread, undef,
	  				   'self_install', undef);
	    if (! defined $self_install) {
	      $self_install = 0;
              require 'WhOrder.pl';
	      # Get the order number: normally the main order, but if a
	      # replacement has been ordered, use that order.
              my $ordernum = ThreadParamGet (20110318, $my_thread, undef,
  					   'ordernum', 0);
              $ordernum = ThreadParamGet (20110318, $my_thread, undef,
					  'ordernum_ntd', $ordernum);
  	      if ($ordernum) {
  	        my @order = WhOrderGet (20011005, $ordernum, undef );
                # order is complete 
                shift @order;
	        foreach my $o (@order) {
	          if (($$o{status} == 1) &&
		      ($$o{callback} eq 'NBNTHREAD2')) { # Acceptable? 
	            $self_install = 1;
	            last;
	          }
	        }
	      }
              if (!$self_install) { # nothing to send or wait for
                require 'ThreadNOP.pl';
	        ThreadNOPCreate ("$my_thread.C7", $TH_SUCCESS, $cust_id);
	      } else { # set up C7 thread then queue to JB2B
	        require 'JB2B.pl';
                require 'ThreadNOP.pl';
	        ThreadNOPCreate ("$my_thread.C7", $TH_DORMANT, $cust_id);
                my $rc = JB2B::QueueNTDUpdate ($cust_id, "$my_thread.C7", 
                                                         $my_thread);
                if ($rc eq '0') {
                  ThreadNeedHelp ("$my_thread.C7", 42); 
	        }
                    } # if !self_install
              # Remember for later 
	      ThreadParamSet (20110318, $my_thread, undef, 'self_install', 
	                                           $self_install);
	    } 
          } # if we have a jb2b_order_id
	} # if C4 = SUCCESS

	if (($C2 == $TH_SUCCESS) && ($C4 == $TH_SUCCESS) &&
	    (!$C12 || ($C12 == $TH_SUCCESS))) {
	    ThreadWindup ("$my_thread.C2");
	    ThreadWindup ("$my_thread.C12");
	    require 'Followup.pl';
	    FollowupDelete (20010926, "$my_thread.C19", 1,
	                     "Provisioning complete");
	    ThreadWindup ("$my_thread.C19");
	    ThreadWindup ("$my_thread.C4");
	    if (($C14 == $TH_SUCCESS) && ($C15 == $TH_SUCCESS) &&
	         ($C13 == $TH_SUCCESS)) { 
	      # the ACS has been done successfully
	      require 'ProvDetails.pl';
	      my $pdetails = ProvDetails::Get($$inst{adsl_prov});
              if ($pdetails && $$pdetails{SMS_INST_COMPLETE} && !$inst->{ "silent" }) {
	        require 'SmsSend2.pl';
	        require 'FileReplace.pl';
	        my $user = GetUserDetailsFromUsernum($cust_id);
	        if ($$user{phone_m} && !$inst->{ "silent" }) {
                    my $repl = {};
                    $repl->{ "ISFIBRECONN" } = $ttype eq "O" ? "Y" : "N";
                    my $template = GetTemplate (20071005, 
                                                $$pdetails{SMS_INST_COMPLETE},
                                                $$user{coy}, $cust_id, {});
	          $$user{phone_m} =~ s/[^\d]//g;
	          my ($rc, $err) = SMS::SendTemplate (20120903, $template, $$user{phone_m}, 
  		                  $cust_id, '', '', '', '', '', '', '', '', $repl );
                  if ($rc) {  # worked so remember this
	             ThreadParamSet (20110318, $my_thread, undef, 'prov_sms_sent', 1);
	  	  } else { # Umm ...
	          }
                } 
	      }
            }
            require "BundleDetails.pl";
	    my %pkg_details = Bundle::GetPkgDetails ($$inst{bundle_type});
            my $cat = NBN_event_category( \%pkg_details );
            log_event( 20211011, $cust_id, "$cat\_PROVISION_COMPLETE" );    

	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0017");
	    return 320;
	}
    } # $state == 301

    if ($state == 304) { # create a success C2 for K thread
      require 'ThreadNOP.pl';
      if (!ThreadNOPCreate ("$my_thread.C2", $TH_SUCCESS, $cust_id)){
        ThreadNeedHelp ($my_thread, 42);
        return;
      }
      return 307;
    }# $state == 304
      
    if ($state == 307) {
	# Wait for the C1 & C2 threads to complete
	my $C1 = ThreadProgress ("$my_thread.C1");
	my $C2 = ThreadProgress ("$my_thread.C2");
	my $C11 = ThreadProgress ("$my_thread.C11");
	if ($C1 == $TH_FAILED) {
	    ThreadNeedHelp ("$my_thread.C1");
	}
	if ($C11 == $TH_SUCCESS) {
	    # The cancellation has now been confirmed: process it like it
	    # should have been in the first place
	    $C2 = $TH_SUCCESS;
	    ThreadWindup ("$my_thread.C11");


	}
	if ($C1 == $TH_SUCCESS) {
	    # Start C2: Wait for provisioning to complete
	    require 'Followup.pl';
	    require 'BundleDetails.pl';
            my $temp = 'NPROV4';
	    my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
            if ($details{ADSL_PROV} eq 'nbn_vo') {
              $C2 = $TH_SUCCESS;
            } else {
              if ($$inst{adsl_prov} =~ m/^FTTB/o) { $temp = 'NPROV3'; } 
              StartFollowup (20101027, "$my_thread.C2", "10B", $cust_id,
		       'follownbn.cgi', $temp, $ttype, '',
		       'Wait for NBN provisioning response');
	      ThreadWindup ("$my_thread.C1");
	    }   
	}
	if ($C2 == $TH_SUCCESS) {
	    # Flag that the service has been deinstalled
	    require 'GRenewal.pl';
	    require 'AdslThreadComm.pl';
	    require 'NBNAVCProxy.pl';
            require "BundleDetails.pl";
	    if ($ttype eq 'N') {
  	        NBNModifyParams (20040715, {cust_id=>$cust_id, inst_st=>4});
	    }
	    else {
	        NBNModifyParams (20040715, {cust_id=>$cust_id, inst_st=>2});
	    }
	    store_col_sphone ($cust_id, $my_thread);
	    AVCProxy::Queue_Del (20160916, $inst);
	    NBNDeleteInprog (20040715, $cust_id, '3M');
	    my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
            my $cat = NBN_event_category( \%details );
            log_event( 20211011, $cust_id, "$cat\_DEPROVISION_COMPLETE" );    

	    my $rnw = GetPkgRenewal ($cust_id);
	    if ($rnw && (($$rnw{renew_method} == 3) || 
	                 ($$rnw{renew_method} == 4))) {
		# Change the renewal method: prevent further renewals.
		UpdatePkgRenewal (20040414, $cust_id, 0, 3, '', 0);
	    }

	    ThreadWindup ("$my_thread.C2");
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0027");
	    ThreadSet ($thread, undef, $TH_SUCCESS, undef);
            my $adslc_thread = ThreadGet ("ADSLC$cust_id");
            if ($adslc_thread) {
                # Advance the auto cancellation thread to 799 if it exists

                ThreadSet ($adslc_thread, 799, $TH_IDLE);
            }
	    shutdown_thread_with_voip ($my_thread, $inst);
	    return;
	}
	if ($C2 == $TH_FAILED) {
	  # extract the failure type (and extra params) from the C2 thread
	    my $fail;
	    my $C2thread = ThreadGet ("$my_thread.C2");
	  if (!$C2thread) {
	      ThreadNeedHelp ($my_thread, 20);
	      return;
	  }
	  if ($$C2thread{params} =~ m/fail=(..)/o) {
	      $fail = $1;
	  }
	  if ($fail eq '01') {
	    # Flag that deinstallation failed (or was cancelled)
	    require 'GRenewal.pl';
	    require 'PkgDetails.pl';  # Not used?
	    require 'VPhone.pl';
	    require 'VPhoneThread.pl';
	    require 'AdslThreadComm.pl';

	    # Restore a "best guess" at the renewal conditions
            UpdatePkgRenewal (20230329, $cust_id, $$adsl{pkg_type},
			      $$adsl{bundle_type}, 0, '', 0);

	    # Restore the voice service(s)
	    my @vp = VPPlanNTDSearch (20170522, $cust_id, $$inst{prod_inst},
				      undef, undef, {}, undef, undef, undef);
	    foreach my $vp (@vp) { VPT_queue_Suspend ($vp, 'Resume'); }

	    ThreadWindup ("$my_thread.C2");
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0028");
	    shutdown_thread ($my_thread);
	    return;
	} else {
	    require 'Email.pl';
	    require 'FileReplace.pl';
	    require 'Followup.pl';
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0043");
	    EmailFileReplace (20020304, 0,
			      "$Config::templ_dir/adsl_fail_int01.em",
			      {CUSTID=>$cust_id, SPHONE=>$$adsl{sphone}},
			      {});
	    StartFollowup (20010926, "$my_thread.C11", '', $cust_id,
			   'followadsl.cgi', 'TADSL1', '',
			   'Wait for investigation of cancellation failure');
	    ThreadWindup ("$my_thread.C2");
	}
	}
    } # $state == 307

    if ($state == 320) {
	require 'NBNAVCProxy.pl';
	AVCProxy::Queue_Add (20160916, $inst);
        return 420;
    } # $state == 320

    if ($state == 390) {
	Log ($cust_id, 'P119', "$$inst{proc_id}|0023");
	return 420;
    } # $state == 390


    if ($state == 420) {
	# Delay the start of billing until cleared by a follow-up screen.
	# This is used for VAN customers.
	require 'Customer.pl';
	require 'PkgDetails.pl'; # Not used?
	my $use = 0;

	my $cust = GetUserDetailsFromUsernum ($cust_id);
	my $cust_flags = CustSplitFlags ($$cust{flag1}, 0);
	if ($$cust_flags{flag_vancust}) { $use = 1; }

	if (!$use) { return 400; }

	my $D3 = ThreadProgress ("$my_thread.D3");
	if ($D3 == $TH_KILLED) {
	    # First time: start a followup
	    require 'Followup.pl';
	    require 'Timer.pl';
	    StartFollowup (20010926, "$my_thread.D3", '', $cust_id,
			       'followadsl.cgi', 'TADSL6', '',
			       'Wait for confirmation to start billing');
	    StartTimer (20081203, "$my_thread.D4", '60D', '', $cust_id,
			"movethread:$my_thread.D3::${TH_SUCCESS}::");
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0041");
	}
	if ($D3 == $TH_SUCCESS) {
	    # Service has been confirmed as completed: start billing
	    ThreadWindup ("$my_thread.D3");
	    return 400;
	}
    } # $state == 420
    
    
    if ($state == 400) {
        # Replace the existing package with the new package, and charge
	# any related fees.
	require 'GPackage.pl';
	require 'PkgDetails.pl';  # not used?
	require 'AdslThreadComm.pl';
	require 'ALineItem.pl';
	require 'Payment.pl';
	require 'PPayment.pl';
	require 'AInvoice.pl';
	require 'ATax.pl';
        require 'Currency.pl';
        require 'Promotion.pl';
	require 'ProvDetails.pl';

	my ($curr, $inprog) = xDSLParamsGet (20040715, $cust_id);
	my $changed = ADSL_what_changed (20070214, $curr, $inprog);
	$changed = {} unless $changed;
	my $flags = {};
	my $plan_id = 0;
	$$flags{CoL} = 1 if $$changed{locn};
	if ($$thread{params} =~ m/pkg_var=(.)/o) { $$flags{variant} = $1; }
	if ($$thread{params} =~ m/voip=(\d+)/) { $plan_id = $1; }
	if (ThreadParamGet (20110318, $my_thread, 0, 'ndc', 0)) {
	    $$flags{NBN_NDC} = 1;
	}

        $$flags{promo_code} = ThreadParamGet (20110318, $my_thread, 0,
                                              'promo_code', '');
        $$flags{override} = ThreadParamGet (20110318, $my_thread, 0, 'override','');

	# Invoice the contract termination fee if the customer was still in
	# contract on their previous package.
	my $fees = PkgTermFee (20070214, $cust_id, $$inprog{pkg_type}, $flags);
	$fees = {    # new installs get charged at start
	    cont_durn=>'continue',
	} if $ttype eq 'B';

        my %inv_codes = (
            term   => '!ADSLCHG002.001',
            change => '!ADSLCHG001.001',
            col    => '!ADSLCHG004.001',
        );
        my $discounts_applicable = $$fees{discounts_applicable};
        my $discounts_applied = 0;
	my @extra_inv = ();
        foreach my $fee_type (qw(term change col)) {
            if ($$fees{$fee_type} || $$discounts_applicable{$fee_type}) {
                my $inv_desc = $inv_codes{$fee_type};
                if ($$discounts_applicable{$fee_type}) {
                    $inv_desc .= GetPromoInvDesc ($$flags{promo_code},
                                     $$discounts_applicable{$fee_type});
                    # Record discounts applied
                    $discounts_applied += $$discounts_applicable{$fee_type};
                }
                push @extra_inv, {desc=>$inv_desc, amt=>$$fees{$fee_type},
                                  tax=>TaxAmount($$fees{$fee_type})};
            }
        }

	# For accounts set up with delayed invoicing, invoice the setup
	# fee
	if ($$thread{params} =~ m/ invoice=([^ ]+)/o) {
	    my ($amt, $desc) = split ':', $1, 2;
	    push @extra_inv, {desc=>$desc, amt=>$amt, tax=>TaxAmount($amt)};
	}

	# MORE WORK: extra_inv needs to be a parameter to ReplacePackage
	my $inv_ref = undef;
	foreach my $extra (@extra_inv) {
	    $inv_ref= AddToInvOrPend (20020805, $inv_ref, 0, $cust_id,
		$$extra{amt}, $$extra{tax}, $$extra{desc}, '');
	    if (!$inv_ref) {
		ThreadNeedHelp ($my_thread, 3);
		return;
	    }
	}

        # Invoice raised - log the promotion code applied if any
        LogDiscountApplied($cust_id, $$flags{promo_code}, $discounts_applied);

	# expire any existing packs purchased before this one
	my ($old_pkg, $tot_credit) = (0, 0);
	my @pkg = PackageSearch (20030612, '', $cust_id, '', '');
	foreach my $pkg (@pkg) {
	    $old_pkg = $$pkg{pkg_type} if $$pkg{status} == 2;
	}

	my $email = NBNThread::GetStateParams400 ($ttype);
	my $need_new_pack = 1;
	if ($ttype eq 'B') {
	    # New installations generally buy the package up-front (to prove
	    # credit worthiness), so don't need to replace it.
	    # It would be good to get rid of this test......
	    $need_new_pack = 0;
    	    $$adsl{pkg_id} = $pkg [$#pkg]->{pkg_id};
	}

	if ($need_new_pack) {
	    $flags = {remove_contract=>1, remove_special=>1, allow_inactive=>1,
		      payment_method=>'invoice', inv_ref=>$inv_ref,
		      contract_duration=>$$fees{cont_durn}};
	    if ($$thread{params} =~ m/pkg_var=(.)/o) { $$flags{variant} = $1; }
	    if ($$adsl{new_rspec}) { $$flags{special} = $$adsl{new_rspec}; }
	} else {
	    $flags = {duration=>'0D', expire_before=>$$adsl{pkg_id},
		      remove_contract=>1, restore_specials=>1,
		      allow_inactive=>1, payment_method=>'invoice',
		      contract_duration=>$$fees{cont_durn}};
	}

        $$flags{promo_code} = ThreadParamGet (20110318, $my_thread, 0,
                                              'promo_code', '');

	my $rv = PackageReplace ($cust_id, $$inprog{bundle_type}, $flags);
	if ($rv =~ m/^S:pkg_repl:succ:\d*:\d*:(\d*)/o) {
	    $tot_credit = $1;
            # if we have new_rspec add specials back in - IAS-224
            if ( $$adsl{new_rspec} ) {
                $rv = UpdatePkgRenewal( 20040414, $cust_id, undef, undef,
		                          $$adsl{new_rspec}, undef );

#     Return of zero may indicate no records changed
#
#                if ( !$rv ) {
#                    ThreadNeedHelp ($my_thread, 50);
#                    return;
#                }
	    }
	} else {
	    ThreadNeedHelp ($my_thread, 6);
	    Log ($cust_id, 'E', $rv);
	    return;
	}

	# Flag that the service has been installed
	NBNModifyParams (20040715, {cust_id=>$cust_id, inst_st=>1});
	store_col_sphone ($cust_id, $my_thread);
	NBNMergeParams (20040715, $cust_id);
	# Set date active on new pack
        ## Where to get the pkg_id from for a new install?
        PkgForceDateActive (20011004, $$adsl{pkg_id}, $cust_id) if $$adsl{pkg_id};
	my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
        my $cat = NBN_event_category( \%details );
        log_event( 20211011, $cust_id, "$cat\_SERVICE_ACTIVE" );

	Log ($cust_id, 'P119', "$$adsl{proc_id}|0021");
        my $newuser = ThreadParamGet (20110318, $my_thread, 0, 'NEW_USER', 0);

        if ($newuser) { # New customer, so shove into either CHN, or NEW
          require 'DLog.pl'; 
          my $dlogname = '';
          if ($$adsl{churn}) { # this was a churn
             $dlogname = sprintf 'COUNT_PKGCHN%03d', $$adsl{pkg_type};
          } else {
            $dlogname = sprintf 'COUNT_PKGNEW%03d', $$adsl{pkg_type};
          }
          DLogAdd( 20070618, "", $dlogname, $$adsl{coy} , 1);
        } 

        # Create recur_promo record if it's a recurring promotion
        # This will also clear out the existing recurring promotion for the
        # customer
        my $result = CreateRecurPromo (20161216, $cust_id, $$flags{promo_code});
        if (!$$result{success}) {
            ThreadNeedHelp ($my_thread, 36);
            Log ($cust_id, 'E', $$result{err}[0]);
            return;
        }
        
        # Update zeroconf with new speed if necessary
        require 'NBV.pl';
        # if new ie zero_conf or existing ie serial no...
        my $zero_conf = ThreadParamGet(20110318, $my_thread, undef, 'need_zeroconf', '');
        if ($zero_conf) {
            # new equipment ordered or we have existing equip to configure
            ThreadCreate (20170406, "$my_thread.C15", "ThreadNOP.pl",
                          '', $cust_id, $TH_DORMANT, 0, '', '', '', 0,
                          1);            
	    NBV::QueueAddZeroConf(20190104,$cust_id,"$my_thread.C15",
	                          "$my_thread");
        } 
        if ($thread->{ params } =~ m/voip=(\d+)/) {
            # we have a phone so configure it on both systems
            NBV::QueueACSMVAdd(20190104, 
                   $cust_id, 
                   $plan_id, 
                   "$my_thread.C13",
                   "$my_thread", 
                   {}, 
                   {});
            # QueueACSMVAdd creates an equivalent dormant thread 
	    # so don't need to do it here
            ThreadCreate (20170406, "$my_thread.C14", "ThreadNOP.pl",
                          '', $cust_id, $TH_DORMANT, 0, '', '', '', 0,
                          1);
            NBV::QueueACSAdd(20190104,
                 $plan_id,
                 "$my_thread.C14",  
                 0,
                 "$my_thread");
    } 

        # Create and send 'plan changed' e-mail
        if ($email) {
            my %repl = (credit => $tot_credit);
            if (!NBNSendLetter ($cust_id, $email, \%repl, 0, $inst)) {
                ThreadNeedHelp ($my_thread, 22);
                return;
            }
        }

	return 404;
    } # $state == 400

    if ($state == 404) { # new state to send 'complete' SMS if necessary.
        # We should be merged by here, if not then wait in Intervention...
        if (! NBNMergeParams (20040715, $cust_id)) {
          return;
	}
	
	my $temp = ThreadParamGet (20110318, $my_thread, undef, 'prov_sms_sent', 0);
	my $C13 = ThreadProgress ("$my_thread.C13");
	my $C14 = ThreadProgress ("$my_thread.C14");
	my $C15 = ThreadProgress ("$my_thread.C15");
	if (!$temp) {
	  if ($C14 == $TH_KILLED) { #probably legacy.  Skip all of this.
	    return 406;
	  }
	  if (($C14 != $TH_SUCCESS) || ($C15 != $TH_SUCCESS) ||
	       ($C13 != $TH_SUCCESS)) {
	    return ;
	  }
          require 'ProvDetails.pl';
	  my $pdetails = ProvDetails::Get($$inst{adsl_prov});

          $inst->{ "silent" } = 0 if !exists $inst->{ "silent" };
          if ($pdetails 
              && $$pdetails{SMS_INST_COMPLETE}
              && !$inst->{ "silent" }) {
	    require 'SmsSend2.pl';
	    require 'FileReplace.pl';
	    my $user = GetUserDetailsFromUsernum($cust_id);
	    if ($$user{phone_m}) {
	      my $template = GetTemplate (20071005, 
	                                       $$pdetails{SMS_INST_COMPLETE},
	                                       $$user{coy}, $cust_id, {});
	      $$user{phone_m} =~ s/[^\d]//g;
              my $repl = {};
              $repl->{ "ISFIBRECONN" } = $ttype eq "O" ? "Y" : "N";

	      my ($rc, $err) = SMS::SendTemplate (20120903, $template, $$user{phone_m}, 
	                 $cust_id, '', '', '', '', '', '', '', '', $repl);
              if ($rc) {  # worked so remember this
	         ThreadParamSet (20110318, $my_thread, undef, 'prov_sms_sent', 1);
	         $temp = 1;
	      } else { # Umm ...
	         ThreadParamSet (20110318, $my_thread, undef, 'prov_sms_sent', 0);
	      }
            }
	  }
	}
        # IF we get here, we tried.  If it failed, nothing much we can do now.
	ThreadWindup ("$my_thread.C13");
	ThreadWindup ("$my_thread.C14");
	ThreadWindup ("$my_thread.C15");
	ThreadWindup ("$my_thread.C7");
	# clean out acs_queue entry. To get here it must have succeeded.
	if ($$thread{params} =~ m/voip=(\d+)/) {
	   require 'NBV.pl';
	   NBV::ACS_Delete_Q($1);
           NBV::ACS_MV_Q_Delete (20190104, $cust_id, $1, 0);
	}
	return 406;
    }


    if ($state == 405) {
      # Legacy - Used to be OLT now done as soon as C2 is happy at 301
      return 406;
    }


    if (($state == 406) || ($state == 408) || ($state == 409) ||
	($state == 412)) {
	require 'AdslThreadLNP.pl';
	return AdslThreadLNP::run_thread ($state, 'X', $thread, $inst);
    }

    if ($state == 413) {
	require 'VPhone.pl';
	if ($$thread{params} =~ m/voip=(\d+)/o) {
          # Voice complete here (LNP or otherwise)
	  Log ($cust_id, 'P119', "$$adsl{proc_id}|0049");
        }
        return 430;
    } # $state == 413

    if ($state == 430) {
	my $canc_param = ThreadParamGet (20110318, $my_thread, undef,
					 'col_cancel_sts', '');
	if ($canc_param =~ m/swapvoip1=(\d+),(\d+)/o) {
	    require 'VPhoneThread.pl';
	    if (!VPT_queue_Changeover ($1, $2)) {
		ThreadNeedHelp ($my_thread, 28);
		return;
	    }
	    ThreadParamSet (20110318, $my_thread, undef,
			    'col_cancel_sts', undef);
	}
	return 480;
    } # $state == 430

    if ($state == 480) {
	# CoL success: cancel the old service number

	return if $$thread{progress} != $TH_IDLE;

	# Create and send 'completed' e-mail
	my $email = NBNThread::GetStateParams480 ($ttype);
	if ($email && !NBNSendEmail3 ($inst, $email)) {
	    ThreadNeedHelp ($my_thread, 22);
	}
	return 482;
    } # $state == 480

    if ($state == 482) {
	# Do we need to wait for the new service to be operational before
	# cancelling the old service?
	require 'ProvDetails.pl';
	my $pdetails = ProvDetails::Get($$inst{adsl_prov});
	if ($pdetails && !$$pdetails{CHECK_OK_BEFORE_CANC}) {
	    # This technology doesn't need to confirm that the new
	    # service works before cancelling the old.  Skip the checks
	    return 481;
	}
	return 483;
    } # $state == 482
    
    
    if ($state == 483) {
        # If we deliberately haven't kicked off the E1, then there's
        # no point in being here.
        my $temp = ThreadParamGet (20110318, $my_thread, undef,
            'need_line_test', 1);
        if (!$temp) {
          return 481;
        }

	# Have the checks that the service is operational succeeded, or have
	# staff told us to continue regardless?
	# If not, delay the cancellation until they have.
	my $E1 = ThreadProgress ("$my_thread.E1");
	my $E8 = ThreadProgress ("$my_thread.E1.E8");
	return 481 if ($E1 == $TH_SUCCESS) || ($E8 == $TH_SUCCESS);
	return;
    } # $state == 483

    if ($state == 481) {
	my $test = ThreadParamGet (20110318, $my_thread, undef,
				   'col_cancel_type', 0);
	if (!$test) {
	    # The new service is the same as the old: nothing to cancel
	    return 998;
	}

	require 'AdslThreadComm.pl';
	ThreadSet ($thread, 480, $TH_DORMANT);
	Adsl_CoL_StartCancelThread (20140625, $cust_id, $my_thread, $adsl,
		'nbn', "movethread:$my_thread:998:${TH_IDLE}::$TH_DORMANT");
	return undef;
    } # $state == 481

    if ($state == 500) {
	# CoL success: cancel the old service

	my $canc_param = ThreadParamGet (20110318, $my_thread, undef,
					 'col_cancel', 0);
	if (!$canc_param) { return 502; }
	my $inst = eval $canc_param;

	require 'JB2B.pl';
	# This goes out to the B2B provisioning system
	# Because CSWeb uses hard-coded followup names, the C1 thread needs
	# to be created using the name of the main thread, not the I thread.
	my $main_thread = $my_thread;  $main_thread =~ s/ADSLI/ADSL/o;
	if (!ThreadCreate (20140415, "$main_thread.C1", "ThreadNOP.pl",
			   '', $cust_id, $TH_DORMANT, 0, '', '', '', 1)) {
	    ThreadNeedHelp ($my_thread, 25);
	    return;
	}
	JB2B::QueueDelCoL ($cust_id, "$main_thread.C1", $my_thread, $inst);
	Log ($cust_id, 'P119', "$$adsl{proc_id}|0009");
	return 501;
    } # $state == 500
    
    
    if ($state == 501) {
	# Wait for the C1 and C2 threads to complete
	my $main_thread = $my_thread;  $main_thread =~ s/ADSLI/ADSL/o;
	my $C1 = ThreadProgress ("$main_thread.C1");
	my $C2 = ThreadProgress ("$main_thread.C2");
	my $C11 = ThreadProgress ("$main_thread.C11");
	if ($C1 == $TH_FAILED) {
	    ThreadNeedHelp ("$main_thread.C1");
	}
	if ($C11 == $TH_SUCCESS) {
	    # The cancellation has now been confirmed: process it like it
	    # should have been in the first place
	    $C2 = $TH_SUCCESS;
	    ThreadWindup ("$main_thread.C11");
	}
	if ($C1 == $TH_SUCCESS) {
	    # Start C2: Wait for provisioning to complete
	    require 'Followup.pl';
	    require 'ProvDetails.pl';
	    my $canc_param = ThreadParamGet (20110318, $my_thread, undef,
					     'col_cancel', 0);
	    if (!$canc_param) {
		ThreadNeedHelp ($my_thread, 20);
		return;
	    }
	    my $inst = eval $canc_param;

            my $temp = 'NPROV4';
            if ($$inst{adsl_prov} =~ m/^FTTB/o) { $temp = 'NPROV3'; } 
	    StartFollowup (20101027, "$main_thread.C2", "10B", $cust_id,
		       'follownbn.cgi', $temp, $ttype, '',
		       'Wait for NBN provisioning response');
	    ThreadWindup ("$main_thread.C1");
	}
	if ($C2 == $TH_SUCCESS) {
	    ThreadWindup ("$main_thread.C2");
	    my $proc_id = ThreadParamGet (20110318, $my_thread, undef,
					  'proc_id', 0);
	    my $old_type = ThreadParamGet (20110318, $my_thread, undef,
					   'old_type', 'nbn');
	    Log ($cust_id, 'P119', "$proc_id|0042");
	    if ($old_type eq 'adsl') {
		# Flag that the service has been deinstalled
    # TEST ME!
		require 'Adsl.pl';
		ModifyADSLParams (20040715, {cust_id=>$cust_id, inst_st=>2});
	    }
	    return 502;
	}
	if ($C2 == $TH_FAILED) {
	    # NBNCo have refused to cancel the service.  Why?  Until this is
	    # understood, ask a human for help.
	    require 'Email.pl';
	    require 'FileReplace.pl';
	    require 'Followup.pl';
	    my $proc_id = ThreadParamGet (20110318, $my_thread, undef,
					  'proc_id', 0);
	    Log ($cust_id, 'P119', "$proc_id|0043");
	    my $canc_param = ThreadParamGet (20110318, $my_thread, undef,
					     'col_cancel', 0);
	    if ($canc_param) {
		my $temp = eval $canc_param;
		EmailFileReplace (20020304, 0,
    # MORE WORK
				  "$Config::templ_dir/adsl_fail_int01.em",
				  {CUSTID=>$cust_id,SPHONE=>$$temp{prod_inst}},
				  {});
	    }
	    StartFollowup (20010926, "$main_thread.C11", '', $cust_id,
			   'followadsl.cgi', 'TADSL1', '',
			   'Wait for investigation of cancellation failure');
	    ThreadWindup ("$main_thread.C2");
	}
    } # $state == 501
    
    
    if ($state == 502) {
	# Cancel the old NBV service
	my $canc_param = ThreadParamGet (20110318, $my_thread, undef,
					 'col_cancel_sts', 0);
	if ($canc_param) {
	    if ($canc_param =~ m/cancel=(\d+)/o) {
		require 'VPhone.pl';
		VPPlanCancel (20101118, $1, '');
		return 503;
	    } elsif ($canc_param =~ m/swapvoip1=(\d+),(\d+)/o) {
         # TEST CODE: To ensure none of these happen any more
		ThreadNeedHelp ("$my_thread"); return;
	    } elsif ($canc_param =~ m/swapvoip2=(\d+),(\d+)/o) {
		require 'MPhone.pl';
		my $chg;
		my @chg = MPChargeSearch (20080515, '', $2, '', '');
		if (@chg == 1) {
		    $chg = $chg[0];
		} else {
		    $chg = MPChargeGetCurrentByPlanID (20080515, $2);
		}
		if (!$chg) { ThreadNeedHelp ("$my_thread", 29); return; }
		MPChargeActivate (20080515, $$chg{chg_id}, 0,
				  {update_dom=>1});
	    }
	}
	return 599;
    } # $state == 502
    
    
    if ($state == 503) {
	# Wait for STS cancellation to complete
	my $canc_param = ThreadParamGet (20110318, $my_thread, undef,
					 'col_cancel_sts', 0);
	if ($canc_param) {
	    if ($canc_param =~ m/cancel=(\d+)/o) {
		require 'VPhone.pl';
		my $plan = VPPlanGet (20090515, $1);
		if ($plan && ($$plan{inst_st} < 20)) { return undef; }
	    }
	}
	return 599;
    } # $state == 503

    if ($state == 599) {
	# It's all over
	ThreadSet ($thread, 599, $TH_SUCCESS); # flag as a success
	ThreadWindup ($my_thread);
	my $main = $my_thread;   $main =~ s/ADSLI/ADSL/o;
	ThreadSetExecutable ($main);
    } # $state == 599


    if ($state == 600) {
	require 'NBNCheck.pl';

	# NB: $my_thread will be "ADSLnnnnnnn.E1" in this thread state
	my $E2 = ThreadProgress ("$my_thread.E2");
	my $E3 = ThreadProgress ("$my_thread.E3");
	my $E8 = ThreadProgress ("$my_thread.E8");
	my ($data_ok, $voice_ok) = (-1) x 2;

	my $stage = ThreadParamGet (20110318, $my_thread, 0,
				   'operational_check_stage', 0);
	if ($stage == 0) {
	    $stage = 1;
	    ThreadParamSet (20110318, $my_thread, 0, 'operational_check_stage',
			    $stage);
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0051");
	}

	if ($E2 == $TH_KILLED) {
	    # First time through: start the query to check for data usage.
	    my $rc;
	    $rc = NBNCheck::DataCheckStart (20180905, $cust_id,
		$$inst{data_avc}, $my_thread.'.E2', $my_thread);
	    if (!$rc) {
		ThreadNeedHelp ($my_thread, 12);
		return;
	    }
	}
	if ($E2 == $TH_SUCCESS) { $data_ok = 1; }
	if ($E2 == $TH_FAILED) { $data_ok = 0; }

	if ($E3 == $TH_KILLED) {
	    # First time through: start the query to check for voice usage.
	    require 'VPhone.pl';
	    require 'VPhoneThread.pl';
	    # WARNING: This only caters for a single phone service!
	    my @vp = VPPlanNTDSearch (20170522, $cust_id, $$inst{prod_inst},
				      undef, undef, {not_cancelled=>1}, undef,
				      $$inst{adsl_prov}, undef);
	    my $prov_type = VPT::GetVoiceProvisionType ($vp[0]);
	    my $ident = $vp[0]->{msn} . ':' . $prov_type;
	    my $rc;
	    $rc = NBNCheck::VoiceCheckStart (20180905, $cust_id,
					$ident,
					$my_thread.'.E3', $my_thread);
	    if (!$rc) {
		ThreadNeedHelp ($my_thread, 13);
		return;
	    }
	}
	if ($E3 == $TH_SUCCESS) { $voice_ok = 1; }
	if ($E3 == $TH_FAILED) { $voice_ok = 0; }

	if (($data_ok < 0) || ($voice_ok < 0)) {
	    # Waiting for the checks to happen.  Try again later.
	    # The daemon that processes E1.E2 & E1.E3 will probably wake this
	    # thread up before the thread engine does.
	    return;
	}

	if ($E8 == $TH_SUCCESS) {
	    # If the followup has been marked as a success, assume that someone
	    # has declared the service to be operational - force our results
	    # to simulate successes. Then drop through the normal success code.
	    $data_ok = $voice_ok = 1;
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0053");
	}

	if ($data_ok && $voice_ok) {
	    # The service is working - commence cancellation of the old service
	    Log ($cust_id, 'P119', "$$adsl{proc_id}|0052");

	    if (($E8 != $TH_KILLED) && ($E8 != $TH_SUCCESS)) {
		# Tell CSWeb that the service is operational now
		my $datatime = ThreadParamGet (20110318, $my_thread, 0,
						'check_data_success_time','');
		my $voicetime = ThreadParamGet (20110318, $my_thread, 0,
						'check_voice_success_time','');
		NBNCheck::CSWeb_Notify ($cust_id, $my_thread,
					$voicetime, $datatime);
	    }
	    # Delete the check queue threads;
	    ThreadWindup ("$my_thread.E2");
	    ThreadWindup ("$my_thread.E3");

	    ThreadSet ($thread, 602, $TH_IDLE);
	    return;
	}

	# Either the data or voice don't seem to be working.  Notify the
	# customer or staff, and retry again after "a while".
	require 'Timer.pl';

	# Remove the threads for failed tests so they'll be run again next
	# time.  Leave successful threads, so we don't lose the time they
	# first succeeded.
	if (!$data_ok) { ThreadWindup ("$my_thread.E2"); }
	if (!$voice_ok) { ThreadWindup ("$my_thread.E3"); }

	# For the first failue, send an email and/or SMS to tell the customer.
	if ($stage == 1) {
	    require 'FileReplace.pl';
	    require 'Email.pl';
	    require 'SmsSend2.pl';
	    require 'AdslThreadComm.pl';
	    my $now = TodayNow1();
	    my $email = 'nbn_opcheck01.html';
	    my $sms = 'nbn_opcheck01.sms';
	    if ($data_ok) {
		$email = 'nbn_opcheck02.html';
		$sms = 'nbn_opcheck02.sms';
	    }
            if (!AdslSendLetter ($cust_id, $email, {}, 0, $inst)) {
                ThreadNeedHelp ($my_thread, 22);
                return;
            }
	    ThreadParamSet (20110318, $my_thread, 0, 'check_email_sent', $now);

	    my $user = GetUserDetailsFromUsernum($cust_id);
	    if ($$user{phone_m}) {
		my $template = GetTemplate (20071005, $sms,
					    $$user{coy}, $cust_id, {});
		$$user{phone_m} =~ s/[^\d]//g;
		my ($rc, $err) = SMS::SendTemplate (20120903, $template,
						    $$user{phone_m}, 
						    $cust_id, '', '', '', '',
						    '', '', '', '', {});
		if (!$rc) {
		    ThreadNeedHelp ($my_thread, 23);
		    return;
		}
		ThreadParamSet (20110318, $my_thread,0,'check_sms_sent',$now);
	    }
	}

	# For the second failure, start a followup ticket in CSWeb (and one
	# in IAS to track it).  For subsequent failures, send updates to the
	# CSWeb ticket.
	if ($stage == 2) {
	    require 'Followup.pl';
	    StartFollowup (20010926, "$my_thread.E8", '14D', $cust_id,
			   'follownbn.cgi', 'NPROV6', '',
			   'Wait for CSWeb investigation of service failure');
	}
	if ($stage >= 2) {
	    my $datatime = ThreadParamGet (20110318, $my_thread, 0,
					   'check_data_success_time','');
	    my $voicetime = ThreadParamGet (20110318, $my_thread, 0,
					    'check_voice_success_time','');
	    NBNCheck::CSWeb_Notify ($cust_id, $my_thread,
				    $voicetime, $datatime);
	}

	# Start a timer to run the next test.
	my $delay = '30m';
	$delay = '24h' if $stage == 1;
	StartTimer (20081203, "$my_thread.E4", $delay, '', $cust_id,
		    ["movethread:$my_thread:600:${TH_IDLE}:601:${TH_DORMANT}",
		     "expedite:$my_thread"]);
	ThreadSet ($thread, 601, $TH_DORMANT);

	ThreadParamSet (20110318, $my_thread, 0, 'operational_check_stage',
			++$stage);
	return;
    } # $state == 600 
    
    
    if ($state == 601) {
	# Wait for the timer to expire, then re-test the service.
	# This code should never get executed - the timer should handle the
	# state change.
	return if $$thread{progress} != $TH_IDLE;
	return 600;
    } # $state == 601
    
    
    if ($state == 602) {
	# Wait for the final ticket notification to CSWeb (if there was one)
	# to be sent.

	# NB: $my_thread will be "ADSLnnnnnnn.E1" in this thread state
	my $E0 = ThreadProgress ("$my_thread.E0");
	if ($E0 == $TH_KILLED) {
	    # The ticket update has been sent, or there wasn't one to send -
	    # Mark this thread as complete.
	    ThreadSet ($thread, 602, $TH_SUCCESS);
	    my $main = $my_thread;   $main =~ s/\.E1//o;
	    ThreadSetExecutable ($main);
	}
	return;
    } # $state == 602


    if ($state == 998) {
	my $E1 = ThreadProgress ("$my_thread.E1");
	my $E8 = ThreadProgress ("$my_thread.E1.E8");
	if ((($E1 == $TH_KILLED) || ($E1 == $TH_SUCCESS)) &&
	    (($E8 == $TH_KILLED) || ($E8 == $TH_SUCCESS))) { 
            log_event( 20211011, $cust_id, "VPHONE_PROVISION_COMPLETE" );    
            log_event( 20211011, $cust_id, "VPHONE_SERVICE_ACTIVE" );    
            log_event( 20211011, $cust_id, "VPHONE_INSTALLATION_COMPLETE" );    

            return 999; 
        }
	return;
    } # $state == 998

    if ($state == 999) {
	if (ThreadParamGet (20110318, $my_thread, 0,
				    '_NBN_Transfer_Loss','')) {
	  # Throw into intervention required to be dealt with
	  # 'later'
          ThreadNeedHelp ($my_thread, 99);
	  return ;
        }
        
	# It's all over
	require 'AdslThreadComm.pl';
        require 'BundleDetails.pl';
	ThreadSet ($thread, 999, $TH_SUCCESS); # flag as a success
	Log ($cust_id, 'P119', "$$adsl{proc_id}|0013");
	my $cop_after_install = ThreadParamGet (20110318, $my_thread, 0,
	                                        'cop_after_install','');
	my $param_after_install = ThreadParamGet (20110318, $my_thread, 0,
	                                          'param_after_install','');
	shutdown_thread ($thread);
	my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
        my $cat = NBN_event_category( \%details );
        log_event( 20211011, $cust_id, "$cat\_INSTALLATION_COMPLETE" );

        if ($cop_after_install && $param_after_install) {
	  require 'Adsl.pl';
	  require 'Debit.pl';
          require 'GAddUser.pl';
	  my $pay_method = {};
          # Run a CoP/T thread to this bundle.
	  #
          my $products = eval($param_after_install);
	  my $sts = 0;
	  foreach my $p (@$products) {
		if ($$p{PROD_CLASS} eq 'STS') { $sts = $p; }
	  }
	  if ($sts) {

          my ($curr, $inprog) = xDSLParamsGet(20040715,$cust_id);
          if (!$$curr{includes_voice}) {
            my @plan = xPPlanSearch( 20120705,
	                        { "not_cancelled" => 1, 
				  "vpplan_only" => 1 },
				{ "cust_id" => $cust_id});

            my $vpplan = $plan[0];
	    ### MORE WORK: Error checking, comment on why we're doing this.
	    $$sts{opt_free_local} = $$vpplan{addon};
	  }
	  }

          # We just need a paymeth to create the CoT thread. 
	  # Ability to actually get money is not important here.
	  # Pick the most likely method and maintain thread fluidity.
	  # Update - Im not sure whats best here. debit_permission => 1 
	  # fails where CC=with perm and DD=unlimited, setting to zero 
	  # fixed this fix this.
          my $payment = DebitGetMethod (20030403,$cust_id,'X',
                                  { "debit_permission" => 0,
				    "ignore_rejects" => 1 });
          if ($payment) {
            if ($$payment{preferred} eq 'credit card') {
              $$pay_method{payment_type} = 'credit card';       
            } else {
              $$pay_method{payment_type} = 'direct debit';
            }
            $$pay_method{cc_allow_expired} = 1;
          }

          my ($rv, $err) = User::AddProduct(20091109,{},$cust_id,$pay_method,
	                                             @$products);
          if (!$rv) {
	      # Failed to start the change of technology.
	      # Save the parameters in an intervention thread to allow
	      # someone to fix it.
              my $error = join "\n", @$err;
	      ThreadCreate (20170406, $my_thread, $module_name, "ttype=$ttype",
	          $cust_id, $TH_DORMANT, $state, '', '', '', 0, 1);
              ThreadNeedHelp ($my_thread, 45);
              ThreadParamSet (20110318, $my_thread, 0,
                              'cop_after_install', $cop_after_install);
              ThreadParamSet (20110318, $my_thread, 0,
                              'param_after_install', $param_after_install);
              ThreadParamSet (20110318, $my_thread, 0,
                              'error', $error);
	  }
	  return '';
	}

    } # $state == 999
    
    
    return undef;
} # NBN::run_thread_row

sub NBNSendLetter {
    my ($cust_id, $email, $extra_repl, $extra_flags, $inst) = @_;
    if ( exists $inst->{ 'silent' } && $inst->{ 'silent' } ) {
        return 1;
    }
    require 'AdslThreadComm.pl';
    require 'BundleDetails.pl';
    require "NBN.pl";
    my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
    my $doctype;
    if ($doctype = $details{THREAD_DOCTYPE}) {
	$doctype =~ s#^.+/##o;  # remove any directory from the doctype
	$email =~ s/^nbn/$doctype/;
    }
    if ( !$inst->{ "includes_voice" } &&
         $inst->{ "byo_router" } ) {
         # this is a data only plan based on inprog so shift to the byo templates
         # rules are in NBN.pl in the following sub
         $email = NBN_which_byo_template( $email, \%details ); 
    }
    if (!AdslSendLetter ($cust_id, $email, $extra_repl, $extra_flags, $inst)) {
	return 0;
    }
    return 1;
} # NBNSendLetter

sub NBNSendEmail1 {
    my ($inst, $email, $thread) = @_;
    require 'Customer.pl';
    require 'Parts.pl';
    require 'Currency.pl';
    require 'BundleDetails.pl';
    require 'WhOrder.pl';
    require 'VPhone.pl';
    require 'AInvoice.pl';
    my $my_thread = $$thread{path};
    my $cust_id = $$inst{cust_id};
    my $cust = GetCustDetails ($cust_id);
    my %details = Bundle::GetPkgDetails ($$inst{bundle_type});
    my $details = \%details;

    if ($$thread{params} =~ m/pkg_var=(.)/o) {
	my $var = PkgVariantDetailsGet ($1) || {};
	require 'Service.pl';
	$details = MergeServParams (20010418, $details, $var);
    }

    my $promo = ThreadParamGet(20110318, $my_thread, undef, 'promo_code','');
    if ($promo) {
      require 'Promotion.pl';
      my $dc = ApplyDiscountPkgDetails (20201008, \%details, $promo,
                                {});

    }
    my $pkg = CvtCrncy1 ($$details{PKG_COST});
    my $admin = CvtCrncy1 ($$details{ADMIN_COST});
    my ($equip, $ship, $excess, $ndc) = (0) x 4;
    my ($vptext, $vpoption) = ('', 0);
    my $equipname = 'BYO NBN Compatible Router';

    # Look at the invoice and override the costs above for any
    # line items that are recognised.
    my $inv_num = ThreadParamGet (20110318, $my_thread, undef, 'inv_num', 0);
    if ($inv_num) { # not needed if no inv_num
      my ($err,$hdr,$lines) = GetProformaFromRef ($inv_num, $$inst{coy});
      foreach my $li (@$lines) {
  	$pkg = $$li{amount} if ($$li{description} =~ m/^!PKG/o);
	$admin = $$li{amount} if ($$li{description} =~ m/^!SETUP/o);
	$ship = $$li{amount} if ($$li{description} =~ m/^!FREIGHT/o);
	$excess = $$li{amount} if ($$li{description} =~ m/^!XPXS/o);
	$ndc = $$li{amount} if ($$li{description} =~ m/^!ADSLCHG008/o);
	if ($$li{description} =~ m/^!(PIAS\d+)/o) {
	    my $part_code = $1;
	    if ($$li{description} =~ m/!ORDER.001\((\d+),(\d+)\)/o) {
		my @o = WhOrderGet (20011005, $1, $2);
		if ($o[1]->{callback}) {
		    $equip = $$li{amount};
		    my $part = PartDescGet($part_code) ||
			{descr=>'equipment unknown'};
		    $equipname = $$part{descr};
		}
	    }
	}
	if ($$li{description} =~ m/^!VPO(\d+)/o) {
	    my $opt_type = $1;
	    require 'MPDetails.pl';
	    $vpoption = $$li{amount};
	    my $details = GetMPSOption ($opt_type) || {NAME=>''};
	    $vptext = $$details{NAME};
	}
      }
    }

    my $cop_after_install = ThreadParamGet(20110318, $my_thread, undef, 'cop_after_install','');
    $cop_after_install = $cop_after_install ? "Y" : "N";
    my $cop_after_interim = ThreadParamGet(20110318, $my_thread, undef, 'cop_after_interim','');
    $cop_after_interim = $cop_after_interim ? "Y" : "N";
   
    my $contract = $$details{CONTRACT_NEW};
    if ($contract) { $contract .= ' months'; }
    else { $contract = 'No Lock-in Contract'; }

    my %extra = (
                 "ISINTERIMFC" => $cop_after_install,
                 "ISFINALFC" => $cop_after_interim,
		 PLANCOST=>FormatMoney2 ($pkg),
		 SETUPFEE=>FormatMoney2 ($admin),
		 EXCESSCOST=>FormatMoney2 ($excess),
		 NDCCOST=>FormatMoney2 ($ndc),
		 CONTRACT=>$contract,
		 EQUIPMENT=>$equipname,
		 EQUIPMENTCOST=>FormatMoney2 ($equip),
		 DELIVERYFEE=>FormatMoney2 ($ship),
		 '1MONTHCOST'=>FormatMoney2 ($pkg+$admin+$equip+$ship+$excess
					     +$ndc+$vpoption),
		 EMAILADMIN=>$$cust{email},
		 );
    if ($vptext) {
	$extra{VPOPTIONCOST} = FormatMoney2 ($vpoption, '', 2);
	$extra{VPOPTIONTEXT} = $vptext;
    }

    return NBNSendLetter ($cust_id, $email, \%extra, 0, $inst);
} # NBNSendEmail1

sub NBNSendEmail3 {
    my ($inst, $email, $extra_repl, $flags) = @_;
    require 'VPhone.pl';
    require 'BundleDetails.pl';
    $extra_repl = {} if ! $extra_repl;
    $flags = {} if !$flags;
    my $cust_id = $$inst{cust_id};
    my %repl = ( "ISFIBRECONN" => 0 );
    my $bundle_details = GetBundleDetails( $inst->{ "bundle_type" });
    $repl{ "ISFIBRECONN" } = exists $bundle_details->{ "INTERIM_BUNDLE_NEW" }
        ? "Y" : "N";    

    # look through the log file to find dates when milestones were reached
    my @lines = ();
    @lines = `$Config::BinaryPath/log_display -u $cust_id -R`
	unless $$flags{skip_dates};
    foreach my $line (@lines) {
	next if $line !~ m/^P119:/o;
	chomp $line;
	my @fields = split ':', $line;
	my ($proc_id, $event) = split '\|', $fields[3];
	next if $proc_id != $$inst{proc_id};
	my ($date) = split ' ', $fields[1];

	# dates 1 and 2 are the same
	if ($event eq '0001') {
	    $repl{DATE1} = FmtDate ($date, 'user_2');
	    $repl{DATE2} = $repl{DATE1};
	}
	# date 3 (payment) is usually event 0003, but allow 0002 as well:
	# if invoiced or free, there won't be a 0003
	if ($event eq '0002') { $repl{DATE3} = FmtDate ($date, 'user_2'); }
	if ($event eq '0003') { $repl{DATE3} = FmtDate ($date, 'user_2'); }
	if ($event eq '0017') { $repl{DATE4} = FmtDate ($date, 'user_2'); }
	# date 5 is supposed to be the completion date (ie 0013).  But this
	# email gets sent before completion, so use the STS working log codes
	# to supply the date
	if ($event eq '0021') { $repl{DATE5} = FmtDate ($date, 'user_2'); }
	if ($event eq '0049') { $repl{DATE5} = FmtDate ($date, 'user_2'); }
    }

    my @vp = VPPlanNTDSearch (20170522, $cust_id, $$inst{prod_inst},
			      undef, undef, {}, undef,
			      $$inst{adsl_prov}, undef);
    foreach my $vp (@vp) {
	$repl{MSN} = $repl{MSN1} = $$vp{msn};
	$repl{VOICEPORT} = $$vp{voice_ntd_port};
    }
    $repl{DATAPORT} = $$inst{data_ntd_port};
    if (%$extra_repl) {
      while (my ($k,$v) = each %$extra_repl) {
         $repl{$k} = $v;
      }
    }
    return NBNSendLetter ($cust_id, $email, \%repl, {dont_need_thread=>1},
			  $inst);
} # NBNSendEmail3

sub NBNThread::DoWhenShipped {
    my ($cust_id, $part, $flags) = @_;
    # $part will be undefined if coming from VPhoneThread.
    require 'NBNSerial.pl';
    require 'AdslThreadComm.pl';
    require 'VPhone.pl';
    require 'ProvDetails.pl';
    $flags = {} if !$flags;
    my @errs = ();
    my $serial_num ='';
    my $inst = NBNParamsGet (20040715, $cust_id) || {};
    my $thread = ThreadGet ("ADSL$cust_id");
    my %serial_hash = ();
    if (!defined $part) {
       ThreadNeedHelp ($thread, 26);
       return (0, ['P:validate:mandatory:serial_num']);
    }

    my $pdetails = ProvDetails::Get($$inst{adsl_prov});
    my $class = 'ERR';
    $serial_num = $$part{serial_num};
    my $cb_type = $$part{callback_type};
    if ($cb_type eq 'NBNTHREAD2') {
        $serial_hash{class} = 'ntd';
        if ( $pdetails ) {
            $pdetails->{ "NEED_DATA_SN" } = 1;
        }
    } elsif (($cb_type eq 'NBNTHREAD') ||  
             ($cb_type eq 'FTTB')) {
      $serial_hash{class} = 'acssn';
      if ($$part{use_mac_acs}) {
        $serial_hash{class} = 'acsmac';
        $serial_num = $$part{mac};
    }
    } else {
      $serial_hash{class} = 'ERR';
    }
    if (%serial_hash) {
	   $serial_hash{code} = $$part{part_code};
	   $serial_hash{serial_num} = $$part{serial_num};
	   $serial_hash{mac_addr} = $$part{mac};
	   $serial_hash{device_type} = $$part{device_type};
    }

    my $rv = 1;
    return (1, {}) if !$thread;  # is this right?
    if ($pdetails && ($$pdetails{NEED_VOICE_SN} ||
                      $$pdetails{NEED_DATA_SN})) {
        if (!%serial_hash) { # can this happen?
          ThreadNeedHelp ($thread, 26);
	  return (0, ['P:validate:mandatory:serial_num']);
	} else {
	    require 'NBV.pl';
            $$thread{params} =~ m/voip=(\d+)/o;
	    my $plan_id = $1;
            $plan_id = 0 if !defined $plan_id;
	    if ($$pdetails{NEED_DATA_SN}) {
 	        SecureGrantAccess('MADSLP');
		# This is historical: should use wh_SNMAC table??
		my %update = ( cust_id => $cust_id );
		# Do we send through the hash, or the scalar?
		if (%serial_hash) {
		  $update{serial_num} = \%serial_hash;
		}
	        my ($rc, $errs) = NBNModifyParams (20040715, \%update);
 	        SecureRevokeAccess('MADSLP');
		if (!$rc) {
		  push @errs, @$errs;
		  $rv = 0;
		} elsif ($$pdetails{NEED_ZEROCONF} && $plan_id) {
		  $rc = NBV::QueueACSMVAdd (20190104, $cust_id, $plan_id,
		                               "$$thread{path}.C13",
					       "$$thread{path}", {},
					       {serial_num=>$serial_num});

                  if ($rc <= 0) {
		    DebugLog($NBV::ACSMVELOG, 
		                     "QueueAdd: $rc, $$thread{path}");  
	          } # if ($rc <= 0) 
                  ThreadCreate (20170406, "$$thread{path}.C15", 
		                "ThreadNOP.pl", '', $cust_id, 
		  	        $TH_DORMANT, 0, '', '', '', 0,
		                1);
	          $rc =  NBV::QueueAddZeroConf (20190104, $cust_id, 
                               "$$thread{path}.C15", "$$thread{path}");
                  if ($rc <= 0) {
                    ThreadNeedHelp("$$thread{path}.C15", 38);
                  } # if ($rc <= 0) 
		} # NEED_ZEROCONF
	    } # need data
	    # Only do if we haven't already errored
	    if ($rv && $$pdetails{NEED_VOICE_SN} && $plan_id) { 
              ThreadCreate (20170406, "$$thread{path}.C14", "ThreadNOP.pl",
                             '', $cust_id, $TH_DORMANT, 0, '', '', '', 0,
                                1);
              my $rc = NBV::QueueACSAdd (20190104, $plan_id, 
		                                "$$thread{path}.C14", 0,
	                                       "$$thread{path}");
              if ($rc <= 0) {
                ThreadNeedHelp("$$thread{path}.C14", 37);
              }
	    } # if need voice sn
        }
    }
    return ($rv, ($rv ? ['S:common:success'] : \@errs));
} # NBNThread::DoWhenShipped

sub NBNThread::NTDReplacement {
    my ($version, $cust_id, $ordernum, $is_repl) = @_;
    exit if !CheckParamList (20200824, 4, @_);
    require 'JB2B.pl';
    my $my_thread = "ADSL$cust_id";

    # Delete the NTDUpdate transaction in JB2B, if it exists.
    JB2B::DeleteFromQueue (20200824, $cust_id);

    # Set up the thread parameters to tell NBNThread about the new order
    # and JB2B whether it's a replacement or not.
    ThreadParamSet (20110318, $my_thread, undef, 'ntd_replacement', $is_repl);
    ThreadParamSet (20110318, $my_thread, undef, 'ordernum_ntd', $ordernum);
    ThreadParamSet (20110318, $my_thread, undef, 'self_install', undef);

    # Delete the threads that drive this stuff: Both will be recreated when
    # the nee order has been shipped.
    ThreadDelete (20010816, "$my_thread.C7", undef);
    ThreadDelete (20010816, "$my_thread.C4", undef);
} # NBNThread::NTDReplacement

# Are we in the middle of dealing with an NBN Loss
sub NBNThread::Losing {
  exit if !CheckParamList (20200706, 2, @_);
  my ($version, $cust_id) = @_;
  require 'GRenewal.pl';
  my $rnw = GetPkgRenewal ($cust_id);
  return 0 if (!$rnw); # WTF?
  return 1 if ($$rnw{renew_method} == 4);
  return 0;
}

# Complete the NBN Loss
sub NBNThread::CompleteLoss {
  exit if !CheckParamList (20200706, 3, @_);
  my ($version, $cust_id, $plan) = @_;
  require 'VPhone.pl';
  require 'Adsl.pl';
  require 'GRenewal.pl';
  require 'GPackage.pl';
  if (!ref $plan) {
    my $tplan = VPPlanGet (20090515, $plan);
    if (!$tplan) {
      return (0, ["E:mphone:no_plan:$plan"]);
    }
    $plan = $tplan;
  }
  if ($$plan{cust_id} != $cust_id) {
    return (0, ["E:vphone:wrong_cust_id:$$plan{plan_id}:$$plan{cust_id}"]);
  }
  my $rnw = GetPkgRenewal ($cust_id);
  if (!$rnw || ($$rnw{renew_method} != 4)) { # WTF?
    return (0, ['E:thread:wrong_state']);
  }
  my @pkgs = PackageSearch (20030612, '', $cust_id, 'future', '');
  my $usercanc = 0;
  foreach my $pkg (@pkgs) {
    # Should we do more sanity checks here?!
    my $rv = CancelPackage (19981215, $$pkg{pkg_id}, $cust_id);
    if ($rv == 0) { # error
      return (0, ['E:']);
    } elsif ($rv == 3) {
      $usercanc = 1;  # about time
    }
  }
  if (!$usercanc) { # user is not cancelled, something has gone wrong
    return (0, ['E:']);
  }

  # Ok, we're good to go. I guess?
  ADSLCancelStart ($cust_id);
  return (1, ['S:common:success']);
}
package NBNThread;

sub GetStateParams100 {
  my ($col) = @_;
  if    ($col eq 'D') { return 'nbn_D01.html'; }
  elsif ($col eq 'F') { return 'nbn_D01.html'; }
  elsif ($col eq 'J') { return 'nbn_J01.em'; }
  return '';
}

sub GetStateParams110 {
  my ($col) = @_;
  if    ($col eq 'B') { return 'nbn_B01.pl'; }
  elsif ($col eq 'E') { return 'nbn_E01.pl'; }
  elsif ($col eq 'G') { return 'nbn_G01.pl'; }
  elsif ($col eq 'O') { return 'nbn_O01.pl'; }
  return '';
}

sub GetStateParams200 {
  my ($col) = @_;
  if ($col eq 'B')    { return 'nbn_B02.pl'; }
  return '';
}

sub GetStateParams301 {
  my ($col) = @_;
  my ($params);
  if ($col eq 'B')         { $$params{failure} = 'nbn_B04.em'; }
  else                     { $$params{failure} = 'nbn_B04.em'; }
  $$params{adsl_fail} = 'nbn_fail';
  return $params;
}

sub GetStateParams480 {
  my ($col) = @_;
  if ($col eq 'B')    { return 'nbn_B03.html'; }
  elsif ($col eq 'E') { return 'nbn_B03.html'; }
  elsif ($col eq 'O') { return 'nbn_B03.html'; }
  else { return ''; }
}

sub GetStateParams400 {
  my ($col) = @_;
  if ($col eq 'D')    { return 'nbn_D02.html'; }
  elsif ($col eq 'E') { return 'nbn_E02.html'; }
  elsif ($col eq 'F') { return 'nbn_D02.html'; }
  elsif ($col eq 'G') { return 'nbn_G02.html'; }
  elsif ($col eq 'O') { return 'nbn_O02.html'; }
  else { return ''; }
}

sub dispstate {
    my ($thread) = @_;
    my $state = $$thread{state};
    if ($state == 0)   { return 'Initialisation'; }
    if ($state == 1)   { return 'Blocking thread'; }
    if ($state == 100) { return 'Phase A: Start installation'; }
    if ($state == 110) { return 'Phase A: Address followup'; }
    if ($state == 111) { return 'Phase A: Address followup'; }
    if ($state == 120) { return 'Phase A: Send progress e-mail'; }
    if ($state == 121) { return 'Phase A: Wait for commencement date'; }
    if ($state == 200) { return 'Phase B: Wait for Payment'; }
    if ($state == 202) { return 'Phase B: Wait for IP addresses'; }
    if ($state == 203) { return 'Phase B: Start IP address followup'; }
    if ($state == 210) { return 'Phase B: Wait 1 day'; }
    if ($state == 211) { return 'Phase B: Cancellation withdrawn'; }
    if ($state == 278) { return 'Phase B: Commence VoIP LNP diversion'; }
    if ($state == 279) { return 'Phase B: Await VoIP LNP diversion'; }
    if ($state == 280) { return 'Phase B: Commence VoIP provisioning'; }
    if ($state == 281) { return 'Phase B: Await VoIP provisioning'; }
    if ($state == 300) { return 'Phase B: Update plan status';}
    if ($state == 301) { return 'Phase C: Wait for Access Appl'; }
    if ($state == 307) { return 'Phase C: Wait for cancellation completion'; }
    if ($state == 308) { return 'Phase C: Send Access Appl'; }
    if ($state == 320) { return 'Phase C: Send request to AVC Proxy'; }
    if ($state == 399) { return 'Phase C: Complete CoL'; }
    if ($state == 400) { return 'Phase D: Inform customer of completion'; }
    if ($state == 404) { return 'Phase D: Send Completion SMS'; }
    if ($state == 405) { return 'Phase D: Start operational service check'; }
    if ($state == 406) { return 'Phase D: Activate STS plan'; }
    if ($state == 408) { return 'Phase D: Start STS porting'; }
    if ($state == 409) { return 'Phase D: Wait for STS porting'; }
    if ($state == 410) { return 'Phase D: Send request to TR69'; }
    if ($state == 411) { return 'Phase D: Wait for TR69 response'; }
    if ($state == 412) { return 'Phase D: Inform customer of plan activation'; }
    if ($state == 413) { return 'Phase D: Wait for STS testing'; }
    if ($state == 420) { return 'Phase D: Wait for billing start'; }
    if ($state == 480) { return 'Phase D: Send "completed" email'; }
    if ($state == 481) { return 'Phase D: Query original serv cancellation'; }
    if ($state == 482) { return 'Phase D: Wait for operational service check';}
    if ($state == 483) { return 'Phase D: Wait for operational service check';}
    if ($state == 500) { return 'Phase D: Begin original serv cancellation'; }
    if ($state == 501) { return 'Phase D: Await original serv cancellation'; }
    if ($state == 502) { return 'Phase D: Swap to new VOIP Service'; }
    if ($state == 503) { return 'Phase D: Cancel original VOIP Service'; }
    if ($state == 599) { return 'Phase D: Cancel original serv complete';}
    if ($state == 600) { return 'Phase D: Operational test queued';}
    if ($state == 601) { return 'Phase D: Waiting for operational test timer';}
    if ($state == 602) { return 'Phase D: Wait for final ticket to CSWeb';}
    if ($state == 998) { return 'Phase D: Wait for operational service check'; }
    if ($state == 999) { return 'Complete'; }
    return 'Illegal state';
} # dispstate

sub dispreason {
    my ($thread) = @_;

    my $state = $$thread{reason};
    if ($state ==  3) { return 'Unable to raise invoice for excess charges'; }
    if ($state ==  6) { return 'Unable to calculate pack credit'; }
    if ($state ==  7) { return 'Unable to fetch NBN parameter record'; }
    if ($state == 12) { return 'Unable to start thread D5'; }
    if ($state == 13) { return 'Unable to start thread D6'; }
    if ($state == 14) { return 'Unable to start thread C4'; }
    if ($state == 16) { return 'Unable to start thread B3'; }
    if ($state == 18) { return 'NBN has been deinstalled'; }
    if ($state == 20) { return 'Parameters missing from thread'; }
    if ($state == 22) { return 'Unable to send e-mail'; }
    if ($state == 23) { return 'Unable to send SMS'; }
    if ($state == 24) { return 'Unable to create invoice'; }
    if ($state == 25) { return 'Unable to start thread C1'; }
    if ($state == 26) { return 'No serial number provided'; }
    if ($state == 27) { return 'Failed to start VoIP provisioning'; }
    if ($state == 28) { return 'Unimplemented phone changeover type'; }
    if ($state == 29) { return 'Unable to locate phone charge record'; }
    if ($state == 34) { return 'Missing LNP thread'; }
    if ($state == 36) { return 'Unable to create recurring promotion'; }
    if ($state == 37) { return 'Unable to queue to ACS system'; }
    if ($state == 38) { return 'Unable to queue to ZeroConf system'; }
    if ($state == 39) { return 'ACS Error finding voice plan'; }
    if ($state == 40) { return 'Service check error response (OLT)'; }
    if ($state == 41) { return 'Unable to get serial number'; }
    if ($state == 42) { return 'Unable to start dummy thread C2'; }
    if ($state == 43) { return 'Duplicate item in wh_part_class'; }
    if ($state == 44) { return 'Illegal item class in wh_part_class'; }
    if ($state == 45) { return 'Failed to start final thread after interim'; }
    if ($state == 50) { return 'Unable to update specials in renewal'; }
    if ($state == 99) { return 'Need to process NBN Loss manually'; }
    return '';
} # dispreason

sub kill_thread {
    my ($thread) = @_;

    if ($$thread{path} !~ m/\./o) {
	# if killing the head thread, remove the in-progress params
	main::NBNDeleteInprog (20040715, $$thread{cust_id}, 0)
	    if $$thread{path} !~ m/^PKGACT/o;
    }
    main::ThreadDelete (20010816, undef, $thread);
} # kill_thread

sub initialise {
    main::ThreadRegisterDispatch ($module_name, {
	'module' => $module_name,
	'run' => \&run_thread,
	'kill' => \&kill_thread,
	'windup' => \&kill_thread,
	'disp_state' => \&dispstate,
	'disp_reason' => \&dispreason,
    });
} # initialise

if (0) {
    # To prevent the compiler whinging about variables used only once
    $Config::ProductionSystem = $Config::BinaryPath = $Config::templ_dir;
    $NBV::ACSMVELOG = 0;
    $NBNThread::SingleStep = 0;
}

1;

#-------------------------------------------------------------------------
# REVISION HISTORY:
# $Log: NBNThread.pl,v $
# Revision 1.81  2025/09/22 03:51:25  ian_j
# Begin state 404 with a check that params are merged and merge if not.
# This ensures thread is not left in an unrecoverable state if merge
# errors.
#
# Revision 1.80  2024/09/24 02:21:54  paulc
# Correct error that causes a C15 thread to wait for modems to be sent
# for BYO installations
#
# Revision 1.79  2024/09/24 02:20:15  ian_j
# Further changes for CoT thread at state 999
#
# Revision 1.78  2024/09/03 04:29:23  hhirsch
# Added FTTB change of speed
#
# Revision 1.77  2024/08/20 23:51:39  ian_j
# Loosened restrictions getting debit method for CoT thread at state 999
#
# Revision 1.76  2024/07/10 01:18:41  ian_j
# bugfix - added 'ignore_rejects' to GetDebitMethod while running cop after
# install.
#
# Revision 1.75  2024/04/11 02:16:35  lwolf
# * Include state 430 in all thread types that may end up
#   with a 'swapvoip1' when provisioning is complete.
# *  Make detection of a SN being returned as a - number
#   more sensible to remove a warning.
#
# Revision 1.74  2024/04/11 01:55:46  ian_j
# swapvoip1 bugfix
#
# Revision 1.73  2023/10/08 21:25:03  lwolf
# Shifted creation of C15 thread to /before/ the queue
# that uses it!
#
# Revision 1.72  2023/09/19 10:42:15  greg
# More Fibre Connect changes [greg], including conditional templates. [paulc]
#
# Revision 1.71  2023/09/08 04:34:32  lwolf
# * Start using bundles to determine packages instead of
#   pkg_types [hhirsch]
# * Added thread type 'O' for Change of Technology (ianj)
# * Added ability to 'single step' threads for debugging
#     (lwolf)
#
# Revision 1.70  2023/01/19 23:49:25  ian_j
# Fixed Intervention on special update at state 400
#
# Revision 1.69  2022/12/13 02:10:00  paulc
# Implement new_rspec (special params to apply after package change)
#
# Revision 1.68  2022/11/15 22:42:29  lwolf
# Renamed data coming in in the 'part' hash to be more
# consistant with other naming.
#
# Revision 1.67  2022/05/20 01:37:51  greg
# Bug fix: deprovisioning the old leg of the service didn't expedite the
# right thread.  [IAS-165]
#
# Revision 1.66  2022/03/02 06:28:32  paulc
# Added more checks to make sure a silent migration really is
# silent.
#
# Revision 1.65  2022/01/18 23:30:56  paulc
# Add a new paramter 'silent' to allow suppresion of emails and SMSs
#
# Revision 1.64  2022/01/18 22:44:29  lwolf
# Don't put the main thread into intervention required if
# qing to zeroconf or ACS fails, put the C1X thread into
# Intervention required instead.
#
# Revision 1.63  2021/11/27 01:03:20  paulc
# Added event logging for BI to code
#
# Revision 1.62  2021/11/22 22:13:14  lwolf
# Now also block on C13 (MountainView) as well as C14
# and C15.
#
# Revision 1.61  2021/10/24 22:00:33  lwolf
# Move creation of C14 thread before the call that can change it.
# Remove the update of the FOF_TRIAL parameter.
#
# Revision 1.60  2021/08/31 06:11:54  paulc
# Multiple bug fixes.
# - Migration to Novus: prevent suspending the VP service if it's already
#   been cancelled
# - Correctedproblem with ZeroConf after CoP
# - Corrected problem with serial number for NTDs
#
# Revision 1.59  2021/07/28 00:53:34  lwolf
# * Apply promotion details (if applicable) when sending
#   initial NBN email, even when we're doing a change
#   that has no invoice yet.
# * Fixed an error in NBNSendEmail1 that predefined a
#   numeric value as '', causing a warning message
#
# Revision 1.58  2021/07/21 01:10:26  lwolf
# * Remove FOF_TRIAL cust_param on end of change of package
#
# Revision 1.57  2021/07/20 06:22:08  krisk
# Added support for transferring services to Novus.
#
# Revision 1.56  2021/07/14 03:01:37  database
# Fixed error that caused us to drop into Intervention required when shipping equipment
# for a data only service (it was breaking looking for a voice component)
#
# Revision 1.55  2021/06/23 17:49:17  paulc
# Changes for high speed packages and BYO modems
#
# Revision 1.54  2021/06/01 00:47:42  lwolf
# When starting an 'F' (Speed Change) thread, then
# set up 'need_line_test' as 0 as Fs do not take part in
# OLT.
#
# Revision 1.53  2021/03/22 06:02:41  lwolf
# In state 999 if we detect an '_NBN_Transfer_Loss' thread param
# then we go into intervention required to flag that we need to
# look at this one.
#
# Revision 1.52  2021/03/09 02:33:43  greg
# Fixed typo
#
# Revision 1.51  2021/03/03 01:03:04  ian_j
# OTT Move to state 301
#
# Revision 1.50  2020/10/26 02:11:37  lwolf
# Fixed a bug in DoWhenShipped that would use defaults for FTTB instead
# of calculating value properly.
#
# Revision 1.49  2020/10/12 23:19:30  lwolf
# Use the 'part' hash in DoWhenShipped instead of just the serial number.
#
# Revision 1.48  2020/09/22 00:19:31  lwolf
# Add 'code' (part code) to serial number hash passed to
# NBNModifyParams
#
# Revision 1.47  2020/08/26 15:53:07  lwolf
# NBN HFC self-install: Store serial numbers/MAC addrs in a separate table (to
# allow multiple per customer).  Thread changes to send the NTD details to
# provisioning after the initial provisioning request, and to allow NTD
# replacement.
#
# Revision 1.46  2020/07/20 05:36:30  lwolf
# * Added column 'K' which is a cancellation thread used when
#   doing an 'NBN Loss'.  Since we've lost the service, we don't
#   have to do cancellation ourselves
# * Add functions to allow external modules to determine if we're
#   in 'NBN Loss' state and to forcibly complete that loss.
#
# Revision 1.45  2020/05/11 01:50:36  lwolf
# Log errors qing to ACSMV Q instead of stopping dead.
#
# Revision 1.44  2020/02/18 00:02:10  lwolf
# Fixed call to NBV::ACS_MV_Q_Delete function.
#
# Revision 1.43  2020/02/16 22:43:26  lwolf
# Now Q to the ACS MV world as well as the old Genie world.
#
# Revision 1.42  2020/01/29 06:17:17  greg
# Use bundle definitions rather than package definitions
#
# Revision 1.41  2020/01/23 02:33:39  lwolf
# Skip 483 if we don't need to do line test.
#
# Revision 1.40  2019/09/02 01:10:16  greg
# - Added logging of NBN Service Transfer registrations
# - Changed the order of state 200 tests, to prevent a race condition when
#   the timer expires just as payment is made.
#
# Revision 1.39  2019/02/04 06:04:49  greg
# Removed printing of the modem "job card" (adsl9.ps) - it's no longer relevant
# for NBN or FTTB.
#
# Revision 1.38  2019/01/08 22:19:57  lwolf
# * Changed calls to some NBV:: functions to new format.
# * Removed information for states 410, 411. These are now handled
#   by C14/C15 processing
#
# Revision 1.37  2018/12/30 23:14:07  greg
# Reformatted the state matrix - in preparation for adding new columns.
# No functionality changed.
#
# Revision 1.36  2018/11/09 01:57:43  lwolf
# * We can now skip the operational line test if
#   thread param 'need_line_test' exists and is 0.
# * We now also check the E8 (CSWeb ticket followup) when waiting
#   in stage 998 to stop race conditions if we finish our threads
#   before they mark the ticket off.
# [installed 2018-10-09]
#
# Revision 1.35  2018/11/09 01:56:56  lwolf
# No longer put the serial number into vp_plan.
#
# Revision 1.34  2018/11/05 03:31:34  greg
# - Added logging of line testing results
# - Changed B02 template replacements for the optional add-on: these are now
#   only populated if the add-on was purchased.  The new templates now use
#   these fields for the first time.
#
# Revision 1.33  2018/10/30 05:48:12  greg
# - Added testing to determine if the service is operational; if not, notift
#   the customer and create a CSWeb ticket.
# - Removed unused state (hang-over from AdslThread)
#
# Revision 1.32  2018/08/23 06:46:18  greg
# Remove the code that generated CSG Waiver replacements.  This is now handled
# by AdslSendLetter
#
# Revision 1.31  2018/04/12 01:18:29  greg
# Removed un-needed function call.
#
# Revision 1.30  2018/04/11 07:55:11  greg
# Correct error with cancelling the old leg of a FTTB CoL
#
# Revision 1.29  2018/03/15 05:28:43  greg
# Corrected error that cancelled the home phone service when a CoL/Cop was
# withdrawn
#
# Revision 1.28  2018/01/22 06:19:54  greg
# Changed sending of the initial email.  This now happens after the address
# validation step (because this is needed to get a DPID into the phone plan
# service address, from which the CSG waiver is generated).  If the address
# fails validation, an email is sent regardless, with the NBN service address.
# Another email will be sent once the address subsequently passes validation,
# which will have the correct address in the CSG waiver.
#
# Revision 1.27  2018/01/02 03:30:52  lwolf
# Removed test in 301 for 'fttb_cpe' and need for voice_avc.
# This is all handled by the C14 and C15 subthreads.
#
# Revision 1.26  2017/12/12 04:59:15  greg
# Allow for a phone option line in the "how much it costs" table in email
# templates
#
# Revision 1.25  2017/11/28 07:32:15  greg
# Permit templates to live in subdirectories
#
# Revision 1.24  2017/11/28 03:18:12  lwolf
# Corrected a 'SecureRevoke' to be SecureRevokeAccess.
# [installed 20170817]
#
# Revision 1.23  2017/08/15 03:30:30  lwolf
# Removed 'validate_only' flag from DoWhenShipped.  We're no longer
#  using this as a validation as well as a 'shipping' function.
# Only do the C14/ACS if the C15/ZeroConf didn't error. Something
#   is very wrong at this point.
#
# Revision 1.22  2017/07/18 01:47:50  lwolf
# * Tidied up creation of threads C14 and C15 to be more consistant
#   with how we do other threads.
# * Rearranged DoWhenShipped to do the params serial number first
#   before the voice one.
# * Commented out the 'returns' from DoWhenShipped when something breaks.
#   This allows the warehouse staff to keep going and we can sort
#   things out later.
#
# Revision 1.21  2017/06/19 05:44:17  greg
# - Removed obsolete state 510.
# - Changed Automatic cancellation thread to cater for customers that stop
#   the cancellation, but do not subsequently renew.
#
# Revision 1.20  2017/06/06 06:34:32  ian_j
# Added update to zeroconf on change of plan
#
# Revision 1.19  2017/06/05 05:28:45  lwolf
# * We now deal with ACS different.  This requires:
#   * C14 Thread to implement ACS voice provisioning
#   * C15 Thread to implement zeroconf (ppp) provisioning.
# * Changed calling of VPPlanNTDSearch to reflect latest version
# * Changed DoWhenShipped to deal with changes to where serial number
#   is stored, based on details in ProvDetails
#
# Revision 1.18  2017/05/29 07:49:46  greg
# Added code to send a new email 24 hours after payment has been processed
#
# Revision 1.17  2017/05/29 07:41:50  greg
# - Rewrite of ACS queueing
# - Send AVCID details for F-type threads to AVC Proxy
# - Added first pass implementation of promotion codes
# - Send SMS on installation completion
#
# Revision 1.16  2017/01/25 00:30:02  greg
# Added ability for operators to override CoL/CoP fees
#
# Revision 1.15  2017/01/24 06:54:32  lwolf
# Remove the C12 thread when the C2 thread fails - needed for the resubmission
# [installed 31/10/16]
#
# Revision 1.14  2016/10/11 22:51:55  greg
# Added missing require file
#
# Revision 1.13  2016/10/11 22:48:36  greg
# - Added AVC Proxy: send AVC details to the iiNet proxy to allow one system
#   to know about all TPG group connections
# - Send all FTTB types to ACS
# [installed 21/9/16]
#
# Revision 1.12  2016/09/14 03:29:09  lwolf
# For some provisioning types (as defined in ProvDetails) we *must*
# check service addresses for wholesaler requests.
#
# Revision 1.11  2016/07/27 00:06:48  greg
# Change when the CSG waiver is sent - now gets sent at start of installation
#
# Revision 1.10  2016/06/30 01:19:08  greg
# - version to align blade and daddy-ll versions.
# - Removed BPEL changes - this project has never been completed
#
# Revision 1.9  2016/06/30 00:21:36  greg
# - Added support for optional fixed IP addresses
# - Replaced provisioning followup screens with JB2B calls
# - Added fees for New Development Charge (NDC)
# - Added Wireless, FTTN and HFC support
# - This version includes much of the BPEL project, which has never been
#   completed, and may never be.  It is checked in now because adding other
#   features is becoming too hard while this unreleased software is present.
#   This version was never released to production, the BPEL changes will be
#   removed in the next version to clear the decks.
#
# Revision 1.8  2015/01/20 04:36:41  greg
# - Skip ACS for FTTB where no equipment has been provided (for wholesalers)
# - Skip provisioning steps for nbn_np service types
#
# Revision 1.7  2015/01/05 06:09:58  ian_j
# - Rearrange address failure processing to be more efficent for non-wholesalers
# - Add support for nbn_vo: NBN voice-only services for wholesalers
# - Added test code for NBN Provisioning by B2B.
#
# Revision 1.6  2014/10/28 00:54:27  greg
# - Added provisioning code for FTTB
# - Added the thread_st interlock to prevent modifications while provisioning
# - Expedite all threads (not just D) on startup - to speed up wholesalers
#
# Revision 1.5  2014/09/08 03:36:50  greg
# - Execute D threads upon creation
# - Don't check addresses for wholesaler accounts
# - Changed the way ACS queueing works
# - Send the NBN_MIGRATE command earlier for xDSL to NBN CoLs
# [ installed 26/8/14 and earlier]
#
# Revision 1.4  2014/07/24 07:00:32  greg
# Added "starting" email for D and F threads
#
# Revision 1.3  2014/07/21 01:14:22  greg
# Added processing for G thread.  Added I thread, to allow cancelling the old
# service following a CoL or CoP.
#
# Revision 1.2  2014/05/16 03:46:49  greg
# Further development:
# - Added followup for failed addresses
# - Added support for C2/C6 threads (installation failure)
# - Changed the mechanism of detecting TR69 completion - doesn't interfere
#   with LNP completion
# - Changed cancelling the old service to a sub-thread - allows that sub-thread
#   to be for a product other than NBN
# - Other bug fixes and cleanup
#
# Revision 1.1  2014/04/15 00:45:46  greg
# Initial revision
#

