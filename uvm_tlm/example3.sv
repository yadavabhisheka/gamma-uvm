//When the consumer controls the pace (it asks for a packet whenever 
//it is ready), use uvm_blocking_get_port in the consumer 
//and uvm_blocking_get_imp in the producer.

`include "uvm_macros.svh"
import uvm_pkg::*;

 class pkt_t extends uvm_object;
    `uvm_object_utils(pkt_t)
    rand bit[7:0]data;
    rand bit[7:0]addr;

    function new(string name = "pkt_t");
        super.new(name);
    endfunction

    function string convert2string();
        return $sformatf("addr=0x%02h , data=0x%02h",addr,data);
    endfunction
 endclass

class producer extends uvm_component;
    `uvm_component_utils(producer)

    uvm_blocking_get_imp #(pkt_t, producer) get_imp;

    function new(string name = "producer",uvm_component parent = null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        get_imp = new("get_imp",this);
    endfunction

    task get(output pkt_t t);
        t = pkt_t::type_id::create("t");
        assert(t.randomize());
         `uvm_info("PROD", $sformatf("Supplying: %s", t.convert2string()), UVM_LOW)
    endtask

endclass

class consumer extends uvm_component;
    `uvm_component_utils(consumer)

    uvm_blocking_get_port #(pkt_t) get_port;

    function new(string name = "consumer",uvm_component parent = null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        get_port = new("get_port",this);
    endfunction

    task run_phase(uvm_phase phase);
        pkt_t p;
        phase.raise_objection(this);
        repeat(3) begin
           get_port.get(p) ;
           `uvm_info("CONS", $sformatf("Pulled: %s",p.convert2string()),UVM_LOW)
            #10ns;
        end
        phase.drop_objection(this);
    endtask
endclass

class my_env extends uvm_env;
    `uvm_component_utils(my_env)
    producer prod;
    consumer cons;

    function new(string name="my_env",uvm_component parent = null);
        super.new(name,parent);        
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        prod = producer::type_id::create("prod",this);
        cons = consumer::type_id::create("cons",this);        
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        cons.get_port.connect(prod.get_imp);
    endfunction

endclass

class my_test extends uvm_test;
    `uvm_component_utils(my_test)
    my_env env;

    function new(string name="my_test",uvm_component parent = null);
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