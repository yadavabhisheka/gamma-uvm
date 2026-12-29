//Suppose consumer is buried inside a sub_env 
//wrapper. The top-level my_env should not reach 
//inside sub_env.cons.put_imp directly 
//(that breaks encapsulation). Instead, sub_env creates a 
//uvm_blocking_put_export, connects its own export to the 
//child's imp, and my_env connects to sub_env.put_export

//Dataflow chain: prod.put_port -> sub.put_export -> 
//sub.cons.put_imp -> executes consumer::put()


import uvm_pkg::*;


class pkt_t extends uvm_object;
    `uvm_object_utils(pkt_t)
    rand bit[7:0] addr;
    rand bit[7:0] data;

    function new(string name = "pkt_t");
        super.new(name);
    endfunction

    function string convert2string();
        return $sformatf("addr=0x%02h data=0x%02h", addr, data);
    endfunction

endclass


class producer extends uvm_component;
    `uvm_component_utils(producer)

    uvm_blocking_put_port #(pkt_t) put_port;

    function new(string name = "producer",uvm_component parent = null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        put_port = new("put_port",this);        
    endfunction

    task run_phase(uvm_phase phase);
        pkt_t p;
        phase.raise_objection(this);
        repeat(3)begin
            p = pkt_t::type_id::create("p");
            assert(p.randomize());
            `uvm_info("PROD", $sformatf("Sending: %s",p.convert2string()),UVM_LOW);
            put_port.put(p); //calls consumer's put()!
            #10ns;
        end
        phase.drop_objection(this);
    endtask
endclass


class consumer extends uvm_component;
    `uvm_component_utils(consumer)

    //Signature: #(TRANS_TYPE, IMP_OWNER_CLASS)
    uvm_blocking_put_imp #(pkt_t, consumer) put_imp;

    function new(string name = "consumer",uvm_component parent = null);
        super.new(name,parent);        
    endfunction
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        put_imp = new("put_imp",this);
    endfunction

    //Mandatory method required by uvm_blocking_put_imp
    task put(pkt_t t);
        `uvm_info("CONS", $sformatf("Received: %s",t.convert2string()),UVM_LOW)
    endtask
endclass

class sub_env extends uvm_component;
    `uvm_component_utils(sub_env)
      consumer cons;
      uvm_blocking_put_export #(pkt_t) put_export;

      function new(string name = "sub_env",uvm_component parent = null);
            super.new(name,parent);
      endfunction  

      function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            cons = consumer::type_id::create("sub_env",this);
            put_export = new("put_export",this);
      endfunction

      function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            put_export.connect(cons.put_imp);
      endfunction


endclass

class my_env extends uvm_env;
    `uvm_component_utils(my_env)
    producer prod;
    sub_env sub;

    function new(string name = "my_env",uvm_component parent = null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        prod = producer::type_id::create("prod",this);
        sub = sub_env::type_id::create("sub",this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        prod.put_port.connect(sub.put_export);
    endfunction
endclass

class my_test extends uvm_test;
    `uvm_component_utils(my_test)
    my_env env;

    function new(string name = "name",uvm_component parent = null);
            super.new(name,parent);        
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = my_env::type_id::create("env",this);
        
    endfunction

endclass

module tb_top;
    initial begin
        run_test("my_test");
    end
endmodule
    
