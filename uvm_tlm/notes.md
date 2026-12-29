# UVM Transaction-Level Modeling (TLM)

## To Understand
```
who calls whom, who owns the method, and how data moves between two UVM components - from basic put/get and port/export/imp up to uvm_analysis_port and uvm_tlm_analysis_fifo
```

### Port vs Export vs Imp

In pure SysV, we connect using mailbox #(T). In UVM, TLM replaces maiboxes so components never need to know who they are talking to - they only declare how they send or receive transactions.

There are three connector type in UVM TLM, and understanding the direction of the .connect() call is the single most important rule:

#### 1. port (■)
 - Initiator / Caller — Calls a method (like put() or get()).
 - It lives where Component that initiates the transfer.

#### 2. export (○)
 - Pass-Through / Forwarder - exposes an imp from a child component up to a parent boundary.
 - It lives in the Wrapper/parent component (like uvm_agent or uvm_env)

#### 3. imp (◆)
 - Implementer / Target  - Actually defines the put() / get() / write() task or fxn.
 - Leaf component that exceutes the logic.

 ```
 The Golden Connection Rule:

 Connections flow from Caller(port) -> Forwarder(export) -> Implementer(imp).
 Always call caller.port.connect(target.imp); in your parent's connect_phase() (usually env or agent).
```

```
Data Direction (put vs. get)?
Do not cofuse method-call direction with data-flow direction:

 - uvm_blocking_put_port -> uvm_blocking_put_imp : caller calls put(txn). Data flows WITH the call (Caller -> Target).

 - uvm_blocking_get_port -> uvm_blocking_get_imp : caller calls get(txn).
 Data flows AGAINST the call (Target -> Caller). The caller pulls data out of the target.

 - uvm_blocking_peek_port -> uvm_blocking_peek_imp: Caller calls peek(txn) to read a copy without removing it.

 - uvm_blocking_transport_port -> uvm_blocking_transport_imp: Bidirectional—caller sends a request and immediately gets a response back in one call (transport(req, rsp)).

```

### TLM Methods & Interfaces

#### PUT
 - put(T t)
 - Blocking (task)
 - waiting until receiver accepts t (can consume simulation time).

#### PUT
 - try_put(T t) / can_put()
 - Non-blocking (fxn)
 - Return 1 immediately if accepted, 0 if full. Never blocks.

#### Get 
 - get(output T t)
 - Blocking (task)
 - Waits until data is available, then pops and returns it in t.

#### Get 
 - try_get(output T t) / can_get()	
 - Non-blocking (function)	
 - Returns 1 if data was retrieved, 0 if empty.

#### Peek 
 - peek(output T t)	
 - Blocking (task)	
 - Waits until data is available, returns a copy without removing it.

#### Analysis 
 - write(T t)
 - Zero-time (function)	
 - 1-to-many broadcast to 0, 1, or N subscribers simultaneously.