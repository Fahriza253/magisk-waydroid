package com.topjohnwu.magisk.core

import com.topjohnwu.magisk.core.utils.RootUtils
import com.topjohnwu.superuser.nio.ExtendedFile
import com.topjohnwu.superuser.nio.FileSystemManager
import java.io.BufferedReader
import java.io.InputStreamReader

/**
 * Authoritative **Waydroid target marker** contract (see [GLOSSARY.md]).
 * Only [hasAuthoritativeMarker] enables full Waydroid container install mode.
 */
object WaydroidTarget {

    const val MARKER_PATH = Const.WAYDROID_TARGET_MARKER
    const val MARKER_VERSION_LINE = "version=1"

    val BOOT_IMAGE_BLOCKED_FLASH_ACTIONS = setOf(
        Const.Value.FLASH_MAGISK,
        Const.Value.PATCH_FILE,
        Const.Value.FLASH_INACTIVE_SLOT,
    )

    /** After [Info.init]; no on-disk I/O (see shell `app_init`). */
    val isBootImageInstallBlocked: Boolean
        get() = Info.isWaydroidMode

    /** Authoritative check before mutating boot images (re-reads marker on worker paths). */
    fun isBootImageInstallBlockedAuthoritative(): Boolean =
        Info.isWaydroidMode || hasAuthoritativeMarker()

    /**
     * Append refusal messages to [console] when boot-image install must not run.
     * @return true when the operation should abort.
     */
    fun appendBootImageInstallRefusal(console: MutableList<String>): Boolean {
        if (!isBootImageInstallBlockedAuthoritative()) return false
        console.addAll(bootImageInstallBlockedMessage())
        return true
    }

    fun markerFile(fs: FileSystemManager = RootUtils.fs): ExtendedFile =
        fs.getFile(MARKER_PATH)

    fun hasAuthoritativeMarker(fs: FileSystemManager = RootUtils.fs): Boolean {
        val file = markerFile(fs)
        if (!file.exists() || file.length() == 0L) return false
        return file.newInputStream().use { stream ->
            BufferedReader(InputStreamReader(stream)).use { reader ->
                reader.lineSequence().any { line ->
                    line.trim() == MARKER_VERSION_LINE
                }
            }
        }
    }

    fun bootImageInstallBlockedMessage(): List<String> = listOf(
        "! Boot-image install is not available on Waydroid container targets",
        "- Install Magisk with the Host installer on your Linux system",
        "- See project docs: Container install / Waydroid target marker",
    )
}