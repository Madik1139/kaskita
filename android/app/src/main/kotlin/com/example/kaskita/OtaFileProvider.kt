package com.example.kaskita

import androidx.core.content.FileProvider

/**
 * Subclass khusus FileProvider untuk mencegah bentrok manifest merger
 * dengan plugin Flutter lain yang juga mendaftarkan FileProvider.
 */
class OtaFileProvider : FileProvider()
