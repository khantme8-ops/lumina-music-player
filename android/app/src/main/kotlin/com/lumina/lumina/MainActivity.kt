package com.lumina.lumina

import com.ryanheise.audioservice.AudioServiceActivity

/**
 * Extends AudioServiceActivity (not FlutterActivity) so that
 * just_audio_background can host the media session and keep playback alive
 * with lock-screen / notification controls.
 */
class MainActivity : AudioServiceActivity()
