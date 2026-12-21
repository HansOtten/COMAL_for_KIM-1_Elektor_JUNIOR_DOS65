# COMAL for KIM-1, Elektor Junior and DOS65

KGN (KIM Gebruikersclub Nederland) COMAL language for 6502.  
Sources and binaries, fixes, documents (with fixes).  
Original author Ruud Uphoff, based upon the Microsoft 6502 Basic interpreter.

## Table of Contents

- [Features](#features)
- [Usage](#usage)
- [License](#license)

## Features

- sources of  COMAL for KIM-1, Elektor Junior and DOS65  
- binaries as output of assembling the sources
  FIX: the CASE dispatch entry and the CONT error number are corrected. 
- the scanned documents
- 
### Tech Stack

- **6502 assembler ptasm**

## History

KGN Comal is a programming language interpreter implementing the structured COMAL programming language.
It reached the Dutch KIM User Club, as a version for the Elektor Junior.
Later on it was enhanced with file I/O for DOS-65.
The binaries (on cassette tape and DOS65 diskimages) and the Short manual were saved by Hans Otten in 2004.
In 2024 the Elektor Junior version was converted to a KIM-1 version, only the character I/O calls needed a change.
The sources were reconstructed in 2026. A bufg in the CASE handling was discovered and a fix created.
The sources can deliver binaries for KIM, Elektor Junior and DOS65 with conditional assembly.

This COMAL is based upon early MICROSOFT BASIC for the 6502, like floating point and many routines.


## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

