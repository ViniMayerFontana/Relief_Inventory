{{-- One printable Help guide (HelpReportController::builder). $guide is an App\Support\HelpGuide: the same
     Markdown-rendered intro and sections the screen page shows (Pages/Help/Guide.vue). --}}
@extends('reports.help.layout')

@section('title', $title)

@section('content')
    @if ($guide->intro !== '')
        <p class="intro">{!! $guide->intro !!}</p> {{-- nosemgrep: blade-raw-echo -- intro renderizada de Markdown do próprio repo --}}
    @endif

    @foreach ($guide->sections as $html)
        <div class="section">
            {!! $html !!} {{-- nosemgrep: blade-raw-echo -- seções renderizadas de Markdown do próprio repo --}}
        </div>
    @endforeach
@endsection
