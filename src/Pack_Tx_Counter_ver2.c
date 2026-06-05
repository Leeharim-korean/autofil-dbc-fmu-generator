#include "Pack_Tx_Counter_ver2.h"

#define FIXED_STEP_MICROSEC 10

int pack_cnt = 0;

// Auto-defined periods/delays from JSON.
const int id_0x100_period = 100*1000/FIXED_STEP_MICROSEC;
const int id_0x100_delay  = 20*1000/FIXED_STEP_MICROSEC;
const int id_0x101_period = 100*1000/FIXED_STEP_MICROSEC;
const int id_0x101_delay  = 20*1000/FIXED_STEP_MICROSEC;
const int id_0x102_period = 100*1000/FIXED_STEP_MICROSEC;
const int id_0x102_delay  = 20*1000/FIXED_STEP_MICROSEC;

// gen section start
// reference
// int id_<hex_value>_tx_flag = 0;
int id_0x100_tx_flag = 0;
int id_0x101_tx_flag = 0;
int id_0x102_tx_flag = 0;
// gen section end

void Pack_Tx_Counter(void)
{
    // gen section start
    // reference
    // id_<hex_value>_tx_flag = 0;
    id_0x100_tx_flag = 0;
    id_0x101_tx_flag = 0;
    id_0x102_tx_flag = 0;
    // gen section end

    // gen section start
    // reference
    // if(pack_cnt >= id_<hex_value>_period && (pack_cnt%id_<hex_value>_period) == id_<hex_value>_delay)
    // {
    //     id_<hex_value>_tx_flag = 1;
    // }
    if(pack_cnt >= id_0x100_period && (pack_cnt % id_0x100_period) == id_0x100_delay)
    {
        id_0x100_tx_flag = 1;
    }
    if(pack_cnt >= id_0x101_period && (pack_cnt % id_0x101_period) == id_0x101_delay)
    {
        id_0x101_tx_flag = 1;
    }
    if(pack_cnt >= id_0x102_period && (pack_cnt % id_0x102_period) == id_0x102_delay)
    {
        id_0x102_tx_flag = 1;
    }
    // gen section end

    pack_cnt++;
}

// gen section start
// reference
// void id_<hex_value>_Tx_flag(int *flag)
// {
//     *flag = id_<hex_value>_tx_flag;
// }

void id_0x100_Tx_flag(int *flag, int *cnt, int *test)
{
    *flag = id_0x100_tx_flag;

    *cnt = pack_cnt;
    *test =  id_0x100_period;
}

void id_0x101_Tx_flag(int *flag)
{
    *flag = id_0x101_tx_flag;
}

void id_0x102_Tx_flag(int *flag)
{
    *flag = id_0x102_tx_flag;
}

// gen section end