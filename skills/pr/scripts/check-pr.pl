#!/usr/bin/env perl
# PreToolUse hook that holds PR creates and edits, by `gh` or an MCP tool, to the pr skill's title rules.

use strict;
use warnings;
use JSON::PP;

my @TYPES = qw(feat fix perf refactor docs test ci chore);
my $EXAMPLE = 'fix(server): log the request path instead of the full URI';

sub gh_pr_calls {
    my ($command) = @_;
    my (@calls, @args, $word);
    my $end_word = sub { push @args, $word if defined $word; undef $word };
    my $end_call = sub {
        $end_word->();
        push @calls, [@args] if "@args" =~ /^gh pr (?:create|edit)\b/;
        @args = ();
    };
    for ($command) {
        while (1) {
            if    (/\G\\\n/gc)                     { }
            elsif (/\G[;&|()\n]/gc)                { $end_call->() }
            elsif (/\G[ \t\r]+/gc)                 { $end_word->() }
            elsif (/\G'([^']*)'/gc)                { $word .= $1 }
            elsif (/\G"((?:[^"\\]|\\.)*)"/gcs)     { $word .= $1 =~ s/\\(["\\\$`])/$1/gr }
            elsif (/\G\\(.)/gcs || /\G(.)/gcs)     { $word .= $1 }
            else                                   { last }
        }
    }
    $end_call->();
    return @calls;
}

sub title_of {
    my @args = @_;
    for my $i (0 .. $#args) {
        return $args[$i + 1] if $args[$i] =~ /^(?:--title|-t)$/ && $i < $#args;
        return $1 if $args[$i] =~ /^--title=(.*)/s;
    }
    return undef;
}

sub problem_with {
    my ($title) = @_;
    my ($type, $subject) = $title =~ /^([a-z]+)(?:\([^()\s]+\))?!?: (\S.*)$/
        or return 'it is not in the form `type(scope): subject`';
    return "`$type` is not one of " . join(', ', @TYPES) unless grep { $_ eq $type } @TYPES;
    return 'the subject ends with a period' if $subject =~ /\.$/;
    my ($first) = split ' ', $subject;
    return "the subject starts with a capital (`$first`), and only code symbols keep their case"
        if $first =~ /^\p{Lu}[^\p{Lu}_.(]*$/;
    return undef;
}

sub pr_writes {
    my ($tool, $input) = @_;
    return [$input->{title}, $tool =~ /(?:pull_request_create|create_pull_request)$/ && $input->{draft}] if $tool ne 'Bash';
    return map {
        my @args = @$_;
        [title_of(@args), $args[2] eq 'create' && grep { /^(?:--draft(?:=.*)?|-d)$/ } @args]
    } gh_pr_calls($input->{command} // '');
}

sub deny {
    my ($reason) = @_;
    print encode_json({
        hookSpecificOutput => {
            hookEventName            => 'PreToolUse',
            permissionDecision       => 'deny',
            permissionDecisionReason => $reason,
        },
    });
    exit 0;
}

my $event = eval { decode_json(do { local $/; <STDIN> }) } or exit 0;
exit 0 unless $event->{tool_name} && $event->{tool_input};

for my $write (pr_writes($event->{tool_name}, $event->{tool_input})) {
    my ($title, $opens_draft) = @$write;
    deny('Open the PR ready for review. Drop the draft option and try again.') if $opens_draft;
    next unless defined $title;
    my $problem = problem_with($title) or next;
    deny("The PR title `$title` breaks the pr skill's rules because $problem. "
        . 'Rewrite it as `type(scope): subject` with a lower-case imperative subject and no trailing period, '
        . "for example `$EXAMPLE`. If this repo uses a different convention, ask the user how to proceed.");
}
