package com.topjohnwu.magisk.test

import androidx.annotation.Keep
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.topjohnwu.magisk.core.Const
import com.topjohnwu.magisk.core.Info
import com.topjohnwu.magisk.core.WaydroidTarget
import com.topjohnwu.magisk.core.download.DownloadNotifier
import com.topjohnwu.magisk.core.download.DownloadProcessor
import com.topjohnwu.magisk.core.ktx.cachedFile
import com.topjohnwu.magisk.core.tasks.FlashZip
import com.topjohnwu.magisk.core.utils.RootUtils
import com.topjohnwu.superuser.Shell
import com.topjohnwu.superuser.ShellUtils
import android.app.Notification
import androidx.core.net.toUri
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@Keep
@RunWith(AndroidJUnit4::class)
class WaydroidLiveSetupTest : TestCommon {

    companion object {
        private var markerBackup: ByteArray? = null
        private var hadMarker = false

        @BeforeClass
        @JvmStatic
        fun before() = TestCommon.prerequisite()
    }

    @After
    fun restoreMarker() {
        val marker = RootUtils.fs.getFile(WaydroidTarget.MARKER_PATH)
        when {
            markerBackup != null -> marker.newOutputStream().use { it.write(markerBackup!!) }
            hadMarker && !marker.exists() -> Unit
            !hadMarker && marker.exists() -> marker.delete()
        }
        markerBackup = null
        hadMarker = false
        Info.init(Shell.getShell())
    }

    private fun withMarker(block: () -> Unit) {
        val marker = RootUtils.fs.getFile(WaydroidTarget.MARKER_PATH)
        hadMarker = marker.exists()
        markerBackup = if (hadMarker) marker.newInputStream().use { it.readBytes() } else null
        Shell.cmd(
            "mkdir -p /data/adb/magisk",
            "printf 'version=1\\n' > ${WaydroidTarget.MARKER_PATH}",
        ).exec()
        Info.init(Shell.getShell())
        block()
    }

    @Test
    fun envCheckSkipsPreinitWhenWaydroidMarkerPresent() {
        assumeTrue("Needs live Magisk env", Environment.isLiveSetup())
        withMarker {
            val code = Shell.cmd(
                "env_check ${Info.env.versionString} ${Info.env.versionCode}",
            ).exec().code
            assertEquals("env_check should pass on Waydroid container", 0, code)
        }
    }

    @Test
    fun suAvailableAfterLiveSetup() {
        assumeTrue(Environment.isLiveSetup())
        val out = ShellUtils.fastCmd("su -c id")
        assertTrue("su should return root uid", out.contains("uid=0"))
    }

    @Test
    fun moduleZipInstallAndRemoveWithWaydroidMarker() {
        assumeTrue(Environment.isLiveSetup())
        assumeTrue(Environment.shamiko())
        withMarker {
            val shamiko = appContext.cachedFile("shamiko_waydroid.zip")
            val notify = object : DownloadNotifier {
                override val context = appContext
                override fun notifyUpdate(id: Int, editor: (Notification.Builder) -> Unit) {}
            }
            runBlocking {
                testContext.assets.open("shamiko.zip").use {
                    DownloadProcessor(notify).handleModule(it, shamiko.toUri())
                }
            }
            assertTrue(
                "Shamiko ZIP install should succeed",
                runBlocking {
                    FlashZip(shamiko.toUri(), mutableListOf(), mutableListOf()).exec()
                },
            )
            val moduleRoot = RootUtils.fs.getFile(Const.MODULE_PATH)
            val installed = moduleRoot.listFiles()?.firstOrNull {
                it.name.contains("shamiko", ignoreCase = true)
            }
            assertNotNull("Shamiko module directory should exist", installed)
            val id = installed!!.name
            Shell.cmd("rm -rf ${Const.MODULE_PATH}/$id").exec()
            assertFalse(RootUtils.fs.getFile(Const.MODULE_PATH, id).exists())
        }
    }

    @Test
    fun daemonHealthyAfterLiveSetup() {
        assumeTrue(Environment.isLiveSetup())
        val ver = ShellUtils.fastCmd("magisk -v")
        assertNotNull(ver)
        assertFalse(ver.isEmpty())
    }
}