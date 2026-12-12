<?php

function load_data($filename) {
    if (!file_exists($filename)) {
        return [];
    }
    $content = file_get_contents($filename);
    $data = json_decode($content, true);
    return is_array($data) ? $data : [];
}

function normalize($input) {
    $input = trim($input);
    $input = strtolower($input);
    $input = preg_replace('/\s+/', '', $input);
    $input = str_replace([".", ",", "?", "!"], "", $input);
    return $input;
}

function get_response($input, $knowledge) {
    if (!is_array($knowledge) || count($knowledge) === 0) {
        return "Maaf, basis pengetahuan sedang kosong.";
    }

    $cleanInput = normalize($input);
    $idxmax = 0;
    $maxScore = -1;

    foreach ($knowledge as $idx => $item) {
        $pattern = normalize($item['input'] ?? '');
        $score = 0;
        similar_text($cleanInput, $pattern, $score);

        if ($score > $maxScore) {
            $maxScore = $score;
            $idxmax = $idx;
        }
    }

    if ($maxScore <= 0) {
        return "Maaf, aku belum punya jawaban untuk pertanyaan itu.";
    }

    $response = $knowledge[$idxmax]['response'] ?? null;
    if (is_array($response)) {
        return $response[random_int(0, count($response) - 1)];
    }

    return is_string($response) && $response !== ''
        ? $response
        : "Maaf, aku belum punya jawaban untuk pertanyaan itu.";
}
