# Automotive Communication Development Terminology

## Overview

This document summarizes industry-standard terminology used in the automotive CAN/CAN FD network development process, from database creation to HIL/vHIL integration. All terms are verified against official documentation or established tool vendor references.

---

## 1. DBC Creation Process

### Communication Matrix
A tabular representation that defines the communication relationships between signals, messages, and network participants (ECUs). Typically maintained in Excel or dedicated tools before being exported to structured formats (DBC, ARXML).

> *"A communications matrix shows the communications relationships between signals, messages and network participants."*
> — [Vector CANdb++ Admin](https://www.vector.com/int/en/products/products-a-z/software/candb/)

### Network Database
The structured file (e.g., DBC for CAN, LDF for LIN, ARXML for AUTOSAR) that formally describes the properties of the vehicle network: nodes (ECUs), messages (BO_), signals (SG_), timing attributes, and encoding rules.

> *"DBC databases describe the properties of the CAN/CAN FD network, the ECUs/LRUs connected to the bus and the messages and signals."*
> — [CANdb++ Manual (PDF)](https://cdn.vector.com/cms/content/products/candb/Docs/CANdb_Manual_EN.pdf)

### Communication Design
The higher-level engineering activity of defining the overall network architecture, including bus topology, message routing, gateway configuration, and timing analysis. In AUTOSAR methodology, this follows a top-down approach starting from the vehicle system description.

> *"AUTOSAR Communication Design"*
> — [Vector PREEvision](https://www.vector.com/int/en/products/products-a-z/software/preevision/autosar-communication-design/)

---

## 2. Developer Configuration Process

### COM Stack Configuration
The process of configuring the AUTOSAR Communication (COM) module within the Basic Software (BSW) layer. This includes setting up I-PDU groups, signal properties, transmission modes, and notification callbacks.

> *"Learning about com configuration in AUTOSAR BSW"*
> — [ETAS RTA Hotline](https://rtahotline.etas.com/confluence/display/RH/Learning+about+com+configuration+in+AUTOSAR+BSW)

### Signal Mapping
The activity of connecting DBC-defined signals to application software variables. For cyclic messages, this mapping is often automated by configuration tools. For event-driven messages, additional application-level logic is required.

### I-PDU Transmission Mode
The AUTOSAR-defined classification of how each I-PDU (Interaction Layer Protocol Data Unit) is triggered for transmission. Defined in the AUTOSAR SWS COM specification:

| Mode | Behavior |
|------|----------|
| **PERIODIC** | I-PDU is sent at a fixed interval (= Cyclic in DBC) |
| **DIRECT** | I-PDU is sent immediately when triggered by the application via `Com_SendSignal()` (= Event-driven) |
| **MIXED** | Combination of PERIODIC and DIRECT |
| **NONE** | I-PDU is not transmitted by COM autonomously |

> *"In the DIRECT method, when signals received from RTE are stored in I-PDU, signals are immediately sent to the lower modules."*
> — [AutosarToday - Demystifying I-PDU Transmission Modes](https://www.autosartoday.com/posts/com_-_demystifying_i-pdu_transmission_modes)

Official specification:
> — [AUTOSAR CP SWS COM R23-11 (PDF)](https://www.autosar.org/fileadmin/standards/R23-11/CP/AUTOSAR_CP_SWS_COM.pdf)

---

## 3. The Cyclic vs Event-Driven Gap

### Problem

DBC files can specify that a message is event-driven (e.g., `GenMsgSendType = NoMsgSendType`), but they **do not define the actual trigger condition**. The trigger logic resides in the Application Layer and is implemented via API calls such as `Com_SendSignal()` or `Com_TriggerIPDUSend()`.

As a result:
- **Cyclic messages**: Automatically mapped during COM Stack Configuration (period derived from `GenMsgCycleTime`)
- **Event-driven messages**: Require manual implementation of the trigger logic in the application software, or manual configuration in the test/HIL environment

### In Context

> "Communication Matrix-based Network Database (DBC) generation is followed by COM Stack Configuration, where cyclic messages are automatically mapped. However, event-driven messages require I-PDU Transmission Mode to be set to DIRECT, and the trigger logic must be implemented at the Application Layer."

---

## References

- [Vector CANdb++ Admin](https://www.vector.com/int/en/products/products-a-z/software/candb/)
- [CANdb++ Manual (PDF)](https://cdn.vector.com/cms/content/products/candb/Docs/CANdb_Manual_EN.pdf)
- [Vector PREEvision - AUTOSAR Communication Design](https://www.vector.com/int/en/products/products-a-z/software/preevision/autosar-communication-design/)
- [AUTOSAR CP SWS COM R23-11 (PDF)](https://www.autosar.org/fileadmin/standards/R23-11/CP/AUTOSAR_CP_SWS_COM.pdf)
- [AutosarToday - Demystifying I-PDU Transmission Modes](https://www.autosartoday.com/posts/com_-_demystifying_i-pdu_transmission_modes)
- [ETAS RTA Hotline - COM Configuration](https://rtahotline.etas.com/confluence/display/RH/Learning+about+com+configuration+in+AUTOSAR+BSW)
- [dSPACE Communication Matrix Manager](https://www.dspace.com/en/pub/home/products/sw/impsw/communicationmatrixmanager.cfm)
