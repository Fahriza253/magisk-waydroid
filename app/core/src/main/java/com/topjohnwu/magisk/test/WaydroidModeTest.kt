package com.topjohnwu.magisk.test

import androidx.annotation.Keep
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.topjohnwu.magisk.core.Info
import com.topjohnwu.magisk.core.WaydroidTarget
import com.topjohnwu.magisk.core.tasks.MagiskInstaller
import com.topjohnwu.magisk.core.utils.RootUtils
import com.topjohnwu.superuser.CallbackList
import com.topjohnwu.superuser.Shell
import com.topjohnwu.superuser.ShellUtils
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@Keep
@RunWith(AndroidJUnit4::class)
class WaydroidModeTest : TestCommon {

    companion object {
        @BeforeClass
        @JvmStatic
        fun before() = TestCommon.prerequisite()
    }

    @Test
    fun heuristicAloneDoesNotEnableWaydroidModeOnAvd() {
        assertFalse(
            "Emulator alone must not enable Waydroid container mode",
            Info.isWaydroidMode,
        )
        if (Info.isEmulator) {
            assertFalse(WaydroidTarget.hasAuthoritativeMarker())
        }
    }

    @Test
    fun waydroidModeContractWhenMarkerPresent() {
        val marker = RootUtils.fs.getFile(WaydroidTarget.MARKER_PATH)
        val hadMarker = marker.exists()
        val priorContents = if (hadMarker) {
            marker.newInputStream().use { it.readBytes() }
        } else {
            null
        }
        try {
            Shell.cmd(
                "mkdir -p /data/adb/magisk",
                "printf 'version=1\\n' > ${WaydroidTarget.MARKER_PATH}",
                "chmod 600 ${WaydroidTarget.MARKER_PATH}",
            ).exec()

            assertTrue(
                "Marker file should be readable as authoritative",
                WaydroidTarget.hasAuthoritativeMarker(),
            )

            val nativeMode = ShellUtils.fastCmd("magisk --waydroid-mode").trim()
            assertEquals("Native magisk --waydroid-mode should match marker", "1", nativeMode)

            val vars = mutableMapOf<String, String>()
            val list = object : CallbackList<String>(Runnable::run) {
                override fun onAddElement(e: String) {
                    val split = e.split("=")
                    if (split.size >= 2) {
                        vars[split[0]] = split[1]
                    }
                }
            }
            Shell.getShell().newJob().add("(app_init)").to(list).exec()
            assertEquals("true", vars["WAYDROID_MODE"])

            Info.init(Shell.getShell())
            assertTrue("App Info should match shell app_init", Info.isWaydroidMode)

            val console = mutableListOf<String>()
            val logs = mutableListOf<String>()
            val blocked = runBlocking {
                MagiskInstaller.Direct(console, logs).exec()
            }
            assertFalse("Direct install must be refused when marker is present", blocked)
            assertTrue(
                console.any { it.contains("Boot-image install", ignoreCase = true) },
            )
        } finally {
            if (priorContents != null) {
                marker.newOutputStream().use { it.write(priorContents) }
            } else if (marker.exists()) {
                marker.delete()
            }
            Info.init(Shell.getShell())
        }
    }
}